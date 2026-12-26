import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Section {
	id: root
	readonly property PwNode sink: Pipewire.defaultAudioSink
	property real brightness: -1    // 0..1; stays -1 without a backlight

	implicitHeight: column.height

	PwObjectTracker { objects: [root.sink] }

	onActiveChanged: if (active) brightnessRead.running = true

	Process {
		id: brightnessRead
		command: ["brightnessctl", "-m", "-c", "backlight"]
		stdout: StdioCollector {
			onStreamFinished: {
				const fields = text.trim().split(",")
				if (fields.length > 3) root.brightness = parseInt(fields[3]) / 100
			}
		}
	}

	// Throttle: at most one brightnessctl call per 50 ms while dragging.
	Timer {
		id: brightnessApply
		interval: 50
		onTriggered: Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(root.brightness * 100) + "%"])
	}

	Column {
		id: column
		width: parent.width
		spacing: Theme.px(18)

		Slider {
			label: "VOLUME"
			value: root.sink?.audio?.volume ?? 0
			onMoved: v => { if (root.sink?.audio) root.sink.audio.volume = v }
		}

		Slider {
			visible: root.brightness >= 0
			label: "BRIGHTNESS"
			value: root.brightness
			onMoved: v => {
				root.brightness = Math.max(0.01, v)
				if (!brightnessApply.running) brightnessApply.start()
			}
		}
	}

	component Slider: Item {
		id: slider
		required property string label
		property real value
		signal moved(real value)

		width: parent.width
		height: Theme.px(42)

		Text {
			text: slider.label
			color: Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Medium; letterSpacing: Theme.px(2.5) }
		}

		Text {
			anchors.right: parent.right
			text: Math.round(slider.value * 100)
			color: Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(14); features: { "tnum": 1 } }
		}

		Item {
			id: track
			readonly property real fill: Math.min(Math.max(slider.value, 0), 1) * width
			anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
			height: Theme.px(16)

			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: parent.width
				height: Theme.px(2)
				color: Theme.hairline
			}

			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: track.fill
				height: Theme.px(2)
				color: Theme.text
			}

			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				x: track.fill - width / 2
				width: Theme.px(14)
				height: width
				radius: width / 2
				color: Theme.text
			}

			MouseArea {
				anchors.fill: parent
				anchors.margins: -Theme.px(8)
				preventStealing: true
				cursorShape: Qt.PointingHandCursor
				function move(v) { slider.moved(Math.min(Math.max(v, 0), 1)) }
				onPressed: mouse => move((mouse.x + anchors.margins) / track.width)
				onPositionChanged: mouse => move((mouse.x + anchors.margins) / track.width)
				onWheel: wheel => move(slider.value + Math.sign(wheel.angleDelta.y) * 0.05)
			}
		}
	}
}
