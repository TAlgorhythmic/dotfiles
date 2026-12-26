import QtQuick

// Base for launcher sections: the staggered open/close reveal and the
// push-back while a device list is open.
Item {
	property real reveal: 0         // 0..1 open progress of this section
	property real dim: 0            // 0..1 device list open
	property real dimOpacity: 0.25
	property bool active: false     // launcher is open: only then run timers and processes

	opacity: reveal * (1 - (1 - dimOpacity) * dim)
	scale: (0.98 + 0.02 * reveal) * (1 - 0.03 * dim)
	transform: Translate { y: (1 - reveal) * Theme.px(12) }
	visible: opacity > 0
	enabled: dim === 0
}
