import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

Item {
	id: root
	property real radius: 28
	property real thickness: 1.5
	property color tint: Qt.rgba(1, 1, 1, 0.08)
	default property alias content: contentArea.data

	Rectangle {
		anchors.fill: parent
		radius: root.radius
		color: root.tint
	}

	// white frost, slightly brighter at the top
	Rectangle {
		anchors.fill: parent
		radius: root.radius
		gradient: Gradient {
			GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.18) }
			GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.1) }
		}
	}

	Rectangle {
		id: shapeMask
		anchors.fill: parent
		radius: root.radius
		visible: false
		layer.enabled: true
	}

	// glass thickness: light gathers at the edges, center stays clearer
	Rectangle {
		anchors.fill: parent
		radius: root.radius
		color: "transparent"
		border { width: 6; color: Qt.rgba(1, 1, 1, 0.35) }
		layer.enabled: true
		layer.effect: MultiEffect {
			blurEnabled: true; blur: 1; blurMax: 16
			autoPaddingEnabled: false
			maskEnabled: true; maskSource: shapeMask
		}
	}

	// specular rim: ring (odd-even fill of two rounded rects) lit at top-left and bottom-right
	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer
		ShapePath {
			strokeWidth: -1
			fillRule: ShapePath.OddEvenFill
			fillGradient: LinearGradient {
				x2: root.width; y2: root.height
				GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.95) }
				GradientStop { position: 0.35; color: Qt.rgba(1, 1, 1, 0.4) }
				GradientStop { position: 0.65; color: Qt.rgba(1, 1, 1, 0.4) }
				GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.85) }
			}
			PathRectangle { width: root.width; height: root.height; radius: root.radius }
			PathRectangle {
				x: root.thickness; y: root.thickness
				width: root.width - 2 * root.thickness; height: root.height - 2 * root.thickness
				radius: root.radius - root.thickness
			}
		}
	}

	Item {
		id: contentArea
		anchors.fill: parent
	}
}
