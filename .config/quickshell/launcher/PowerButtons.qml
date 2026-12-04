import QtQuick
import Quickshell

Section {
	id: root
	property int armed: -1          // index of the button waiting for its confirming second press
	signal triggered()

	readonly property var actions: [
		{ icon: "\u{F033E}", command: ["loginctl", "lock-session"] },
		{ icon: "\u{F0594}", command: ["systemctl", "suspend"] },
		{ icon: "\u{F0343}", command: ["hyprshutdown", "-t", "Logging out…"] },
		{ icon: "\u{F0709}", command: ["hyprshutdown", "-t", "Restarting…", "-p", "systemctl reboot"], confirm: true },
		{ icon: "\u{F0425}", command: ["hyprshutdown", "-t", "Shutting down…", "-p", "systemctl poweroff"], confirm: true, danger: true }
	]

	implicitWidth: buttons.width
	implicitHeight: buttons.height

	onActiveChanged: armed = -1

	Timer { id: disarm; interval: 3000; onTriggered: root.armed = -1 }

	Row {
		id: buttons
		spacing: Theme.px(14)

		Repeater {
			model: root.actions

			Rectangle {
				id: button
				required property var modelData
				required property int index
				readonly property bool isArmed: root.armed === index

				width: Theme.px(54)
				height: width
				radius: width / 2
				color: isArmed ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
				border { width: isArmed ? 0 : Theme.px(1); color: Theme.hairline }
				Behavior on color { ColorAnimation { duration: 150 } }

				Text {
					anchors.centerIn: parent
					text: button.isArmed ? "again?" : button.modelData.icon
					color: button.isArmed ? Theme.accentInk : button.modelData.danger ? Theme.danger : Theme.text
					font {
						family: button.isArmed ? Theme.font : Theme.iconFont
						pixelSize: Theme.px(button.isArmed ? 11 : 20)
						weight: Font.Medium
					}
				}

				MouseArea {
					id: area
					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: {
						if (button.modelData.confirm && !button.isArmed) {
							root.armed = button.index
							disarm.restart()
							return
						}
						root.armed = -1
						root.triggered()
						Quickshell.execDetached(button.modelData.command)
					}
				}
			}
		}
	}
}
