// Short moves (< GLIDE_MAX_CELLS) glide the cursor between cells; longer
// jumps snap it and draw the frozen trail. The shader draws the cursor
// itself, so ghostty's own cursor must be hidden:
//
//     cursor-opacity = 0
//     custom-shader  = "~/.config/ghostty/cursor_mixed.glsl"


// --- CONFIGURATION ---
const float GLIDE_MAX_CELLS = 5.0;   // moves shorter than this glide, longer ones trail
const float CELL_ASPECT     = 0.5;   // cell width / height; the cursor's width isn't a cell for bar/underline styles
const float GLIDE_DURATION  = 0.14;  // seconds
const float TRAIL_DURATION  = 0.3;   // seconds
const float BG_OPACITY      = 0.85;  // text-under-cursor mask threshold
const float AA              = 1.0;   // edge antialiasing in pixels
const vec4  TRAIL_COLOR        = vec4(.502, 0.98, 1., 1.0);
const vec4  TRAIL_COLOR_ACCENT = vec4(.0, 0., 1., 1.0);

// sRGB -> linear: uniforms arrive as sRGB, iChannel0 and the output are linear.
vec3 sRGBToLinear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float easeOutCubic(float x) {
	return 1.0 - pow(1.0 - x, 3.0);
}

float sdfRect(vec2 p, vec2 center, vec2 halfSize) {
	vec2 d = abs(p - center) - halfSize;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Cursor rects are (left, top-edge, width, height), y-up: the rect spans [y - h, y].
vec2 rectCenter(vec4 r) {
	return vec2(r.x + r.z * 0.5, r.y - r.w * 0.5);
}

// Based on Inigo Quilez's 2D distance functions: https://iquilezles.org/articles/distfunctions2d/
float seg(vec2 p, vec2 a, vec2 b, inout float s, float d) {
	vec2 e = b - a;
	vec2 w = p - a;
	vec2 proj = a + e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
	d = min(d, dot(p - proj, p - proj));

	float c0 = step(0.0, p.y - a.y);
	float c1 = 1.0 - step(0.0, p.y - b.y);
	float c2 = 1.0 - step(0.0, e.x * w.y - e.y * w.x);
	float allCond = c0 * c1 * c2;
	float noneCond = (1.0 - c0) * (1.0 - c1) * (1.0 - c2);
	s *= mix(1.0, -1.0, step(0.5, allCond + noneCond));
	return d;
}

float sdfParallelogram(vec2 p, vec2 v0, vec2 v1, vec2 v2, vec2 v3) {
	float s = 1.0;
	float d = dot(p - v0, p - v0);
	d = seg(p, v0, v3, s, d);
	d = seg(p, v1, v0, s, d);
	d = seg(p, v2, v1, s, d);
	d = seg(p, v3, v2, s, d);
	return s * sqrt(d);
}

vec2 norm(vec2 value, float isPosition) {
	return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

// Picks whether the trail starts at the cursor's top-left or top-right vertex.
float startVertexFactor(vec2 c, vec2 p) {
	float condition1 = step(p.x, c.x) * step(c.y, p.y);
	float condition2 = step(c.x, p.x) * step(p.y, c.y);
	return 1.0 - max(condition1, condition2);
}

// Block cursor `progress` of the way from prev to cur, keeping the target cell's glyph on top.
vec4 drawCursor(vec4 tex, vec2 fragCoord, vec4 prev, vec4 cur, float progress) {
	vec2 center   = mix(rectCenter(prev), rectCenter(cur), progress);
	vec2 halfSize = mix(prev.zw, cur.zw, progress) * 0.5;
	vec3 rgb      = sRGBToLinear(mix(iPreviousCursorColor.rgb, iCurrentCursorColor.rgb, progress));

	float coverage = 1.0 - smoothstep(0.0, AA, sdfRect(fragCoord, center, halfSize));
	if (coverage <= 0.0) return tex;

	float inTarget = 1.0 - step(0.0, sdfRect(fragCoord, rectCenter(cur), cur.zw * 0.5));
	float text     = smoothstep(min(BG_OPACITY, 0.999), 1.0, tex.a) * inTarget;
	return mix(tex, mix(vec4(rgb, 1.0), tex, text), coverage);
}

vec4 drawTrail(vec4 base, vec2 fragCoord, vec4 prevPx, vec4 curPx, float elapsed) {
	vec2 vu   = norm(fragCoord, 1.);
	vec4 cur  = vec4(norm(curPx.xy, 1.), norm(curPx.zw, 0.));
	vec4 prev = vec4(norm(prevPx.xy, 1.), norm(prevPx.zw, 0.));

	float vertexFactor = startVertexFactor(cur.xy, prev.xy);
	float inverted     = 1.0 - vertexFactor;
	vec2 v0 = vec2(cur.x + cur.z * vertexFactor, cur.y - cur.w);
	vec2 v1 = vec2(cur.x + cur.z * inverted, cur.y);
	vec2 v2 = vec2(prev.x + cur.z * inverted, prev.y);
	vec2 v3 = vec2(prev.x + cur.z * vertexFactor, prev.y - prev.w);

	float sdfCursor  = sdfRect(vu, rectCenter(cur), cur.zw * 0.5);
	float sdfTrail   = sdfParallelogram(vu, v0, v1, v2, v3) + .007;
	float remaining  = pow(1.0 - clamp(elapsed / TRAIL_DURATION, 0.0, 1.0), 3.0);
	float lineLength = distance(rectCenter(cur), rectCenter(prev));

	vec4 trail = mix(TRAIL_COLOR_ACCENT, base, 1. - smoothstep(0., sdfTrail, 0.007));
	trail = mix(TRAIL_COLOR, trail, 1. - smoothstep(0., sdfTrail, 0.006));
	trail = mix(trail, TRAIL_COLOR, step(sdfTrail, 0.));
	trail = mix(TRAIL_COLOR_ACCENT, trail, 1. - smoothstep(0., sdfCursor + .002, 0.004));
	trail = mix(TRAIL_COLOR, trail, 1. - smoothstep(0., sdfCursor + .002, 0.004));
	return mix(trail, base, 1. - smoothstep(0., sdfCursor, remaining * lineLength));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
	vec4 tex = texture(iChannel0, fragCoord / iResolution.xy);
	fragColor = tex;

	if (iCursorVisible == 0 || iFocus == 0) return;
	if (iCurrentCursorStyle == CURSORSTYLE_BLOCK_HOLLOW ||
			iCurrentCursorStyle == CURSORSTYLE_LOCK) return;

	vec4 cur  = iCurrentCursor;
	vec4 prev = iPreviousCursor;
	// An all-zero previous cursor is the first frame after launch.
	if (dot(prev.zw, prev.zw) == 0.0) prev = cur;

	vec2 cellSize = vec2(cur.w * CELL_ASPECT, cur.w);
	bool glide    = length((cur.xy - prev.xy) / cellSize) < GLIDE_MAX_CELLS;
	float elapsed = iTime - iTimeCursorChange;
	float progress = glide ? easeOutCubic(clamp(elapsed / GLIDE_DURATION, 0.0, 1.0)) : 1.0;

	fragColor = drawCursor(tex, fragCoord, prev, cur, progress);
	if (!glide) fragColor = drawTrail(fragColor, fragCoord, prev, cur, elapsed);
}
