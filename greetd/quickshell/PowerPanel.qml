import QtQuick
import Quickshell

Rectangle {
	implicitWidth: 294
	implicitHeight: 94
	radius: 35
	color: Theme.panel

	Row {
		anchors { top: parent.top; topMargin: 12; horizontalCenter: parent.horizontalCenter }

		Repeater {
			model: [
				{ label: "Sleep", action: "suspend", color: Theme.sleep, icon: "M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z" },
				{ label: "Restart", action: "reboot", color: Theme.restart, icon: "M21 12a9 9 0 1 1-9-9c2.5 0 4.9 1 6.7 2.7L21 8 M21 3v5h-5" },
				{ label: "Shut down", action: "poweroff", color: Theme.shutdown, icon: "M12 2v10 M18.4 6.6a9 9 0 1 1-12.8 0" }
			]

			Column {
				id: button
				required property var modelData
				width: 91
				spacing: 8

				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter
					width: 47
					height: width
					radius: width / 2
					color: area.containsMouse ? Qt.alpha(button.modelData.color, 0.2) : "transparent"
					border { width: 1.5; color: button.modelData.color }

					Icon {
						anchors.centerIn: parent
						path: button.modelData.icon
						size: 18
						color: button.modelData.color
					}

					MouseArea {
						id: area
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onClicked: Quickshell.execDetached(["systemctl", button.modelData.action])
					}
				}

				Label {
					anchors.horizontalCenter: parent.horizontalCenter
					text: button.modelData.label
					size: 12
				}
			}
		}
	}
}
