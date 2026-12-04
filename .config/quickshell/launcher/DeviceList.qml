import QtQuick
import Quickshell.Bluetooth

// Wi-Fi networks or Bluetooth devices, shown in place of the clock ring.
// Takes keyboard focus while open: Up/Down select, Enter connects or disconnects, Esc goes back.
Item {
	id: root
	property string kind: "wifi"
	property bool open: false
	property real progress: 0       // 0..1 open animation
	property int current: 0
	property string passwordFor     // network waiting for a passphrase
	signal closeRequested()

	readonly property bool isWifi: kind === "wifi"
	readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
	readonly property bool powered: isWifi ? Wifi.powered : adapter?.enabled ?? false
	readonly property var items: isWifi ? Wifi.networks.map(n => ({
		name: n.name,
		connected: n.connected,
		status: n.connected ? "Connected" : Wifi.pending === n.name ? "Connecting…" : n.known ? "Saved" : "",
		secured: n.secured,
		signal: n.signal,
		source: n
	})) : (adapter?.devices.values ?? [])
		.filter(d => d.deviceName)
		.sort((a, b) => b.connected - a.connected || b.paired - a.paired)
		.map(d => ({
			name: d.name,
			connected: d.connected,
			status: d.connected ? "Connected" : d.state === BluetoothDeviceState.Connecting ? "Connecting…" : d.pairing ? "Pairing…" : d.paired ? "Paired" : "",
			battery: d.batteryAvailable ? Math.round(d.battery * 100) + "%" : "",
			signal: -1,
			source: d
		}))

	width: Theme.px(460)
	height: column.height
	opacity: progress
	scale: 0.96 + 0.04 * progress
	visible: progress > 0

	onOpenChanged: {
		current = 0
		passwordFor = ""
		if (open) forceActiveFocus()
		if (adapter && !isWifi) adapter.discovering = open && adapter.enabled
	}

	// Rescan while the Wi-Fi list is open.
	Timer {
		interval: 5000
		repeat: true
		running: root.open && root.isWifi
		triggeredOnStart: true
		onTriggered: Wifi.refresh(true)
	}

	function activate(item) {
		if (!isWifi) {
			const device = item.source
			if (device.connected) device.disconnect()
			else if (device.paired) device.connect()
			else device.pair()
		} else if (item.connected) {
			Wifi.disconnect()
		} else if (item.secured && !item.source.known) {
			passwordFor = item.name
			password.text = ""
			password.forceActiveFocus()
		} else {
			Wifi.connect(item.source, "")
		}
	}

	function togglePower() {
		if (isWifi) Wifi.setPowered(!Wifi.powered)
		else if (adapter) adapter.enabled = !adapter.enabled
	}

	Keys.onPressed: event => {
		switch (event.key) {
		case Qt.Key_Escape:
			if (passwordFor) { passwordFor = ""; forceActiveFocus() }
			else closeRequested()
			break
		case Qt.Key_Up: current = Math.max(0, current - 1); break
		case Qt.Key_Down: current = Math.min(items.length - 1, current + 1); break
		case Qt.Key_Return:
		case Qt.Key_Enter: if (items[current]) activate(items[current]); break
		}
		event.accepted = true   // nothing leaks to the media keys behind the list
	}

	Column {
		id: column
		width: parent.width
		spacing: Theme.px(14)

		Item {
			width: parent.width
			height: Theme.px(36)

			Text {
				anchors.verticalCenter: parent.verticalCenter
				text: root.isWifi ? "Wi-Fi" : "Bluetooth"
				color: Theme.text
				font { family: Theme.font; pixelSize: Theme.px(26); weight: Font.Light }
			}

			Rectangle {
				id: powerSwitch
				anchors { right: parent.right; verticalCenter: parent.verticalCenter }
				width: Theme.px(38)
				height: Theme.px(20)
				radius: height / 2
				color: root.powered ? Theme.accent : "transparent"
				border { width: root.powered ? 0 : Theme.px(1.2); color: Theme.textDim }

				Rectangle {
					width: Theme.px(14)
					height: width
					radius: width / 2
					anchors.verticalCenter: parent.verticalCenter
					x: root.powered ? parent.width - width - Theme.px(3) : Theme.px(3)
					color: root.powered ? Theme.accentInk : Theme.textDim
					Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
				}

				MouseArea {
					anchors.fill: parent
					cursorShape: Qt.PointingHandCursor
					onClicked: root.togglePower()
				}
			}
		}

		Rectangle { width: parent.width; height: 1; color: Theme.hairline }

		ListView {
			id: list
			width: parent.width
			height: Math.min(count, 7) * Theme.px(48)
			clip: true
			model: root.items
			currentIndex: root.current
			boundsBehavior: Flickable.StopAtBounds
			onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

			delegate: Item {
				id: entry
				required property var modelData
				required property int index

				width: list.width
				height: Theme.px(48)

				Rectangle {
					anchors.fill: parent
					radius: Theme.px(10)
					color: Theme.hover
					visible: entry.index === root.current
				}

				Text {
					anchors { left: parent.left; leftMargin: Theme.px(14); right: details.left; rightMargin: Theme.px(12); verticalCenter: parent.verticalCenter }
					text: entry.modelData.name
					elide: Text.ElideRight
					color: entry.modelData.connected ? Theme.accent : Theme.text
					font { family: Theme.font; pixelSize: Theme.px(16) }
				}

				Row {
					id: details
					anchors { right: parent.right; rightMargin: Theme.px(14); verticalCenter: parent.verticalCenter }
					spacing: Theme.px(12)

					Text {
						anchors.verticalCenter: parent.verticalCenter
						text: [entry.modelData.status, entry.modelData.battery].filter(Boolean).join(" · ")
						color: Theme.textDim
						font { family: Theme.font; pixelSize: Theme.px(13) }
					}

					Text {
						anchors.verticalCenter: parent.verticalCenter
						visible: entry.modelData.secured ?? false
						text: "\u{F033E}"
						color: Theme.textDim
						font { family: Theme.iconFont; pixelSize: Theme.px(14) }
					}

					// Signal strength as four rising bars.
					Row {
						anchors.verticalCenter: parent.verticalCenter
						visible: entry.modelData.signal >= 0
						spacing: Theme.px(2)

						Repeater {
							model: 4

							Rectangle {
								required property int index
								anchors.bottom: parent.bottom
								width: Theme.px(3)
								height: Theme.px(5 + index * 3)
								radius: Theme.px(1)
								color: index < entry.modelData.signal ? Theme.text : Theme.hairline
							}
						}
					}
				}

				MouseArea {
					anchors.fill: parent
					cursorShape: Qt.PointingHandCursor
					onClicked: {
						root.current = entry.index
						root.activate(entry.modelData)
					}
				}
			}
		}

		Text {
			visible: list.count === 0
			width: parent.width
			horizontalAlignment: Text.AlignHCenter
			topPadding: Theme.px(20)
			bottomPadding: Theme.px(20)
			text: !root.powered ? (root.isWifi ? "Wi-Fi is off" : "Bluetooth is off")
				: root.isWifi ? "Looking for networks…" : "Looking for devices…"
			color: Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(15) }
		}

		// Passphrase for a secured network that has no saved profile.
		Column {
			visible: root.passwordFor !== ""
			width: parent.width
			spacing: Theme.px(8)

			Text {
				text: "Password for " + root.passwordFor
				color: Theme.textDim
				font { family: Theme.font; pixelSize: Theme.px(13) }
			}

			TextInput {
				id: password
				width: parent.width
				echoMode: TextInput.Password
				color: Theme.text
				selectionColor: Theme.accent
				font { family: Theme.font; pixelSize: Theme.px(17) }
				onAccepted: {
					const network = Wifi.networks.find(n => n.name === root.passwordFor)
					if (network) Wifi.connect(network, text)
					root.passwordFor = ""
					root.forceActiveFocus()
				}
			}

			Rectangle { width: parent.width; height: 1; color: Theme.accent }
		}

		Text {
			visible: root.isWifi && Wifi.error !== ""
			width: parent.width
			wrapMode: Text.Wrap
			text: Wifi.error
			color: Theme.danger
			font { family: Theme.font; pixelSize: Theme.px(13) }
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: "↑↓ select   ⏎ connect   esc back"
			color: Theme.textDim
			opacity: 0.7
			font { family: Theme.font; pixelSize: Theme.px(12); letterSpacing: Theme.px(1) }
		}
	}
}
