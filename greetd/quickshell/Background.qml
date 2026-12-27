import QtQuick
import QtQuick.Shapes

Image {
	id: root
	source: "background.jpg"
	fillMode: Image.PreserveAspectCrop

	Shape {
		anchors.fill: parent
		ShapePath {
			strokeWidth: -1
			fillGradient: RadialGradient {
				centerX: root.width / 2; centerY: root.height / 2
				focalX: centerX; focalY: centerY
				centerRadius: root.height * 0.65
				GradientStop { position: 0; color: Qt.rgba(0, 0, 0.03, 0.5) }
				GradientStop { position: 1; color: Qt.rgba(0, 0, 0.03, 0.15) }
			}
			PathRectangle { width: root.width; height: root.height }
		}
	}
}
