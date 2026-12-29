import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../launcher"

// Controls for streaming PC audio to the tablet and using its microphone, backed by ~/bin/tablet-audio.
PanelWindow {
	id: root

	WlrLayershell.namespace: "tablet"

	property bool shown: false
	property var status: ({ state: "off" })
	property int volume: 0
	signal closeRequested()

	readonly property string script: Quickshell.env("HOME") + "/bin/tablet-audio"
	readonly property string iconFont: "IosevkaTerm Nerd Font"
	readonly property int maxVolume: 61
	readonly property bool streaming: status.state === "streaming"
	readonly property bool off: status.state === "off"

	function changeVolume(value: real): void {
		const next = Math.round(Math.min(Math.max(value, 0), maxVolume))
		if (next === volume) return
		volumeReader.running = false
		volume = next
		volumeWriter.send()
	}

	onShownChanged: if (shown) volumeReader.running = true

	Timer {
		interval: 1000
		repeat: true
		running: root.shown
		triggeredOnStart: true
		onTriggered: statusReader.running = true
	}

	Process {
		id: statusReader
		command: [root.script, "status"]
		stdout: StdioCollector { onStreamFinished: if (text) root.status = JSON.parse(text) }
	}

	Process {
		id: toggler
		onExited: statusReader.running = true
	}

	Process {
		id: volumeReader
		command: [root.script, "get-volume"]
		stdout: StdioCollector { onStreamFinished: if (text.trim()) root.volume = Number(text) }
	}

	// adb is slower than a drag, so only the latest value is sent once the previous call ends.
	Process {
		id: volumeWriter
		property int sent: -1

		function send(): void {
			if (running) return
			sent = root.volume
			exec([root.script, "set-volume", sent])
		}

		onExited: if (sent !== root.volume) send()
	}

	component SwitchRow: Rectangle {
		id: row
		property string icon
		property string title
		property string detail
		property bool active
		signal clicked()

		width: parent.width
		height: 59
		radius: 10
		color: rowArea.containsMouse ? Theme.hover : "transparent"

		Text {
			id: rowIcon
			anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
			text: row.icon
			color: row.active ? Theme.accent : Theme.textDim
			font { family: root.iconFont; pixelSize: 22 }
		}

		Column {
			anchors { left: rowIcon.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
			spacing: 2

			Text {
				text: row.title
				color: row.active ? Theme.accent : Theme.text
				font { family: Theme.font; pixelSize: 14 }
			}

			Text {
				text: row.detail
				color: Theme.textDim
				font { family: Theme.font; pixelSize: 11 }
			}
		}

		MouseArea {
			id: rowArea
			anchors.fill: parent
			hoverEnabled: true
			onClicked: row.clicked()
		}
	}

	screen: Quickshell.screens[0]
	visible: shown
	color: "transparent"
	exclusiveZone: 0
	anchors { top: true; right: true }
	margins { top: 8; right: 8 }
	implicitWidth: 360
	implicitHeight: content.height + 42

	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "tablet-audio"

	Rectangle {
		anchors.fill: parent
		radius: 14
		color: Qt.rgba(10 / 255, 15 / 255, 20 / 255, 0.88)
		border { width: 1; color: Theme.hairline }
	}

	Column {
		id: content
		anchors { left: parent.left; right: parent.right; top: parent.top; margins: 21 }
		spacing: 10

		Item {
			width: parent.width
			height: 27

			Text {
				id: headerIcon
				height: 23
				verticalAlignment: Text.AlignVCenter
				text: "\u{F02CB}"
				color: Theme.text
				font { family: root.iconFont; pixelSize: 18 }
			}

			Text {
				anchors { left: headerIcon.right; leftMargin: 5 }
				height: 23
				verticalAlignment: Text.AlignVCenter
				text: "Tablet Audio"
				color: Theme.text
				font { family: "Inter Light"; pixelSize: 18 }
			}

			Rectangle {
				anchors.right: parent.right
				width: closeLabel.width + 16
				height: 23
				radius: 8
				color: closeArea.containsMouse ? Theme.hover : "transparent"

				Text {
					id: closeLabel
					anchors.centerIn: parent
					text: "✕"
					color: closeArea.containsMouse ? Theme.danger : Theme.textDim
					font { family: root.iconFont; pixelSize: 14 }
				}

				MouseArea {
					id: closeArea
					anchors.fill: parent
					hoverEnabled: true
					onClicked: root.closeRequested()
				}
			}
		}

		SwitchRow {
			icon: "\u{F0425}"
			active: !root.off
			title: root.off ? "Off" : root.streaming ? "Streaming" : "Waiting for tablet"
			detail: root.streaming ? `${root.status.delay_ms} ms tablet delay · ${root.status.underruns} underruns · 44.1 kHz`
				: `Click to ${root.off ? "start" : "stop"}`
			onClicked: toggler.exec([root.script, "toggle"])
		}

		SwitchRow {
			icon: active ? "\u{F036C}" : "\u{F036D}"
			active: root.status.mic ?? false
			title: active ? "Microphone on" : "Microphone off"
			detail: `Click to ${active ? "stop" : "start"}`
			onClicked: toggler.exec([root.script, "mic-toggle"])
		}

		Item {
			width: parent.width
			height: 31

			Text {
				id: volumeIcon
				anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
				text: "\u{F057E}"
				color: Theme.textDim
				font { family: root.iconFont; pixelSize: 18 }
			}

			MouseArea {
				id: slider
				readonly property real travel: width - knob.width
				anchors { left: volumeIcon.right; leftMargin: 5; right: parent.right; rightMargin: 14 }
				height: parent.height

				function follow(mouse: var): void { root.changeVolume((mouse.x - knob.width / 2) / travel * root.maxVolume) }

				onPressed: mouse => follow(mouse)
				onPositionChanged: mouse => follow(mouse)
				onWheel: wheel => root.changeVolume(root.volume + Math.sign(wheel.angleDelta.y))

				Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; radius: 1; color: Theme.hairline }
				Rectangle { anchors.verticalCenter: parent.verticalCenter; width: knob.x + knob.width / 2; height: 2; radius: 1; color: Theme.text }

				Rectangle {
					id: knob
					anchors.verticalCenter: parent.verticalCenter
					x: root.volume / root.maxVolume * slider.travel
					width: 14
					height: 14
					radius: 7
					color: Theme.text
				}
			}
		}
	}
}
