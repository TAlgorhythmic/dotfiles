import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../launcher"

// Controls for streaming PC audio to the tablet, backed by ~/bin/tablet-audio.
PanelWindow {
	id: root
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
		command: [root.script, "toggle"]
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

		Rectangle {
			width: parent.width
			height: 59
			radius: 10
			color: toggleArea.containsMouse ? Theme.hover : "transparent"

			Text {
				id: powerIcon
				anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
				text: "\u{F0425}"
				color: root.off ? Theme.textDim : Theme.accent
				font { family: root.iconFont; pixelSize: 22 }
			}

			Column {
				anchors { left: powerIcon.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
				spacing: 2

				Text {
					text: root.off ? "Off" : root.streaming ? "Streaming" : "Waiting for tablet"
					color: root.off ? Theme.text : Theme.accent
					font { family: Theme.font; pixelSize: 14 }
				}

				Text {
					text: root.streaming ? `${root.status.delay_ms} ms tablet delay · ${root.status.underruns} underruns · 44.1 kHz`
						: `Click to ${root.off ? "start" : "stop"}`
					color: Theme.textDim
					font { family: Theme.font; pixelSize: 11 }
				}
			}

			MouseArea {
				id: toggleArea
				anchors.fill: parent
				hoverEnabled: true
				onClicked: toggler.running = true
			}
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
