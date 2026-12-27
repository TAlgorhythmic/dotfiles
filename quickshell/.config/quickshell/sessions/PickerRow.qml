import QtQuick
import "../launcher"

Rectangle {
	id: root
	property string icon
	property string label
	property string detail
	property color tint: Theme.text
	property bool filled: true
	property bool selected: false
	signal clicked()

	implicitHeight: Theme.px(66)
	radius: height / 2
	color: selected ? Theme.selection : area.containsMouse ? Theme.hover : "transparent"

	Rectangle {
		id: badge
		anchors { left: parent.left; leftMargin: Theme.px(8); verticalCenter: parent.verticalCenter }
		width: Theme.px(50)
		height: width
		radius: width / 2
		color: root.filled ? root.tint : "transparent"
		border { width: root.filled ? 0 : Theme.px(1.5); color: root.tint }

		Text {
			anchors.centerIn: parent
			text: root.icon
			color: root.filled ? Theme.accentInk : root.tint
			font { family: Theme.iconFont; pixelSize: Theme.px(22) }
		}
	}

	Text {
		anchors { left: badge.right; leftMargin: Theme.px(18); right: detail.left; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
		text: root.label
		textFormat: Text.PlainText
		elide: Text.ElideRight
		color: Theme.text
		font { family: Theme.font; pixelSize: Theme.px(19) }
	}

	Text {
		id: detail
		anchors { right: parent.right; rightMargin: Theme.px(25); verticalCenter: parent.verticalCenter }
		text: root.detail
		color: Theme.textDim
		font { family: Theme.font; pixelSize: Theme.px(15) }
	}

	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.clicked()
	}
}
