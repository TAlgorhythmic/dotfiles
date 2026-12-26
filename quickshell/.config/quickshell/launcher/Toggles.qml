import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Section {
	id: root
	property bool dnd: false
	readonly property BluetoothDevice btConnected: Bluetooth.devices.values.find(d => d.connected) ?? null
	signal openList(string kind)

	implicitHeight: column.height

	onActiveChanged: if (active) { dndRead.running = true; Wifi.refresh(false) }

	Process {
		id: dndRead
		command: ["swaync-client", "-D"]
		stdout: StdioCollector { onStreamFinished: root.dnd = text.trim() === "true" }
	}

	Column {
		id: column
		width: parent.width
		spacing: Theme.px(26)

		ToggleRow {
			label: "Wi-Fi"
			detail: Wifi.ssid
			on: Wifi.connected
			onClicked: root.openList("wifi")
		}

		ToggleRow {
			label: "Bluetooth"
			detail: root.btConnected?.name ?? ""
			on: root.btConnected !== null
			onClicked: root.openList("bluetooth")
		}

		ToggleRow {
			label: "Do not disturb"
			on: root.dnd
			onClicked: {
				Quickshell.execDetached(["swaync-client", "-d"])
				root.dnd = !root.dnd
			}
		}
	}

	component ToggleRow: Item {
		id: row
		required property string label
		property string detail
		property bool on
		signal clicked()

		width: parent.width
		height: Theme.px(28)
		opacity: area.containsMouse ? 0.75 : 1

		Row {
			anchors.verticalCenter: parent.verticalCenter
			spacing: Theme.px(10)

			Text {
				text: row.label
				color: Theme.text
				font { family: Theme.font; pixelSize: Theme.px(17) }
			}

			Text {
				text: row.detail
				color: Theme.textDim
				font { family: Theme.font; pixelSize: Theme.px(17) }
			}
		}

		Rectangle {
			anchors { right: parent.right; verticalCenter: parent.verticalCenter }
			width: Theme.px(9)
			height: width
			radius: width / 2
			color: row.on ? Theme.accent : "transparent"
			border { width: row.on ? 0 : Theme.px(1.2); color: Theme.textDim }
		}

		MouseArea {
			id: area
			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: row.clicked()
		}
	}
}
