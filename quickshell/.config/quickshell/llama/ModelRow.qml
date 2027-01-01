import QtQuick
import QtQuick.Shapes
import "../launcher"

Rectangle {
	id: root
	property string icon
	property string label
	property string detail
	property string description     // second line, shown while selected
	property string status
	property real progress: -1      // 0..1 while loading, -1 if unknown
	property color tint: Theme.textDim
	property bool selected: false
	signal clicked()
	signal doubleClicked()

	readonly property bool expanded: selected && description !== ""
	readonly property bool loading: status === "starting"

	implicitHeight: Theme.px(66)
	radius: height / 2
	color: selected ? Theme.selection : area.containsMouse ? Theme.hover : "transparent"

	Item {
		id: badge
		anchors { left: parent.left; leftMargin: Theme.px(8); verticalCenter: parent.verticalCenter }
		width: Theme.px(50)
		height: width

		Rectangle {
			anchors.fill: parent
			radius: width / 2
			color: root.status === "ready" ? root.tint : "transparent"
		}

		// waiting: dotted, stopping: dashed, loading: faint ring under the progress arc
		Shape {
			visible: root.status !== "ready"
			anchors.fill: parent
			preferredRendererType: Shape.CurveRenderer

			ShapePath {
				fillColor: "transparent"
				strokeColor: root.loading ? Theme.hairline : root.tint
				strokeWidth: Theme.px(["waiting", "stopping", "failed"].includes(root.status) ? 2.5 : 1.5)
				strokeStyle: ["waiting", "stopping"].includes(root.status) ? ShapePath.DashLine : ShapePath.SolidLine
				dashPattern: root.status === "waiting" ? [1, 2] : [3.5, 2]
				PathAngleArc { centerX: badge.width / 2; centerY: centerX; radiusX: centerX - Theme.px(1.25); radiusY: radiusX; sweepAngle: 360 }
			}
		}

		Shape {
			id: arc
			visible: root.loading
			anchors.fill: parent
			preferredRendererType: Shape.CurveRenderer

			ShapePath {
				fillColor: "transparent"
				strokeColor: root.tint
				strokeWidth: Theme.px(2.5)
				capStyle: ShapePath.RoundCap
				PathAngleArc {
					centerX: badge.width / 2; centerY: centerX; radiusX: centerX - Theme.px(1.25); radiusY: radiusX
					startAngle: -90
					sweepAngle: 360 * (root.progress < 0 ? 0.25 : root.progress)
					Behavior on sweepAngle { NumberAnimation { duration: 200 } }
				}
			}

			RotationAnimation on rotation {
				running: root.visible && root.loading && root.progress < 0
				from: 0
				to: 360
				duration: 1200
				loops: Animation.Infinite
				onStopped: arc.rotation = 0
			}
		}

		Text {
			anchors.centerIn: parent
			text: root.icon
			color: root.status === "ready" ? Theme.accentInk : root.tint
			font { family: Theme.iconFont; pixelSize: Theme.px(22) }
		}
	}

	Text {
		id: label
		anchors { left: badge.right; leftMargin: Theme.px(18); right: detail.left; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter; verticalCenterOffset: root.expanded ? -Theme.px(12) : 0 }
		text: root.label
		textFormat: Text.PlainText
		elide: Text.ElideRight
		color: Theme.text
		font { family: Theme.font; pixelSize: Theme.px(19) }
	}

	Text {
		id: detail
		anchors { right: parent.right; rightMargin: Theme.px(25); verticalCenter: label.verticalCenter }
		text: root.detail
		color: root.tint
		font { family: Theme.font; pixelSize: Theme.px(15); features: { "tnum": 1 } }
	}

	Text {
		visible: root.expanded
		anchors { left: label.left; top: label.bottom; topMargin: Theme.px(2) }
		text: root.description
		color: Theme.textDim
		font { family: Theme.font; pixelSize: Theme.px(14) }
	}

	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.clicked()
		onDoubleClicked: root.doubleClicked()
	}
}
