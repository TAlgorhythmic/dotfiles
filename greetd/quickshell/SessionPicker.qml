import QtQuick

Rectangle {
	id: root
	required property var sessions
	property int currentIndex: 0
	property bool open: false

	implicitWidth: row.width + 35
	implicitHeight: 36
	radius: height / 2
	color: open || area.containsMouse ? Theme.panelHover : Theme.panel

	Row {
		id: row
		anchors.centerIn: parent
		spacing: 11

		Icon {
			anchors.verticalCenter: parent.verticalCenter
			path: "M4 3h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z M8 21h8 M12 17v4"
			color: Theme.accent
		}
		Label {
			anchors.verticalCenter: parent.verticalCenter
			text: root.sessions[root.currentIndex].name
			size: 13
		}
		Icon {
			anchors.verticalCenter: parent.verticalCenter
			path: "M6 9l6 6 6-6"
			size: 13
		}
	}

	MouseArea {
		id: area
		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.open = !root.open
	}

	Rectangle {
		visible: root.open
		anchors { top: parent.bottom; topMargin: 7; horizontalCenter: parent.horizontalCenter }
		width: 318
		height: options.height + 14
		radius: 27
		color: Theme.menu
		border { width: 1; color: Qt.rgba(1, 1, 1, 0.08) }

		Column {
			id: options
			anchors.centerIn: parent
			width: parent.width - 14

			Repeater {
				model: root.sessions

				Rectangle {
					id: option
					required property var modelData
					required property int index
					readonly property bool selected: root.currentIndex === index

					width: options.width
					height: 41
					radius: height / 2
					color: selected || optionArea.containsMouse ? Theme.panelHover : "transparent"

					Label {
						anchors { left: parent.left; leftMargin: 17; verticalCenter: parent.verticalCenter }
						text: option.modelData.name
						size: 13
					}

					Rectangle {
						anchors { right: parent.right; rightMargin: 17; verticalCenter: parent.verticalCenter }
						width: 8
						height: width
						radius: width / 2
						color: option.selected ? Theme.accent : "transparent"
						border { width: option.selected ? 0 : 1; color: Theme.textDim }
					}

					MouseArea {
						id: optionArea
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onClicked: {
							root.currentIndex = option.index
							root.open = false
						}
					}
				}
			}
		}
	}
}
