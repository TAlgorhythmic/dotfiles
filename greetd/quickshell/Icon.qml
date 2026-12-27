import QtQuick
import QtQuick.Shapes

// Stroked SVG path drawn on a 24x24 grid.
Item {
	id: root
	required property string path
	property real size: 17
	property color color: Theme.text
	property real strokeWidth: 2

	implicitWidth: size
	implicitHeight: implicitWidth

	Shape {
		width: 24
		height: 24
		scale: root.width / 24
		transformOrigin: Item.TopLeft
		preferredRendererType: Shape.CurveRenderer

		ShapePath {
			strokeColor: root.color
			strokeWidth: root.strokeWidth
			fillColor: "transparent"
			capStyle: ShapePath.RoundCap
			joinStyle: ShapePath.RoundJoin
			PathSvg { path: root.path }
		}
	}
}
