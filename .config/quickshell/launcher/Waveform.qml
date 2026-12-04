import QtQuick
import Quickshell
import Quickshell.Io

// Live audio bars from cava; a static shape while nothing plays.
Item {
	id: root
	property bool running: false
	property real progress: 0     // played part of the track, 0..1
	readonly property int bars: 56
	readonly property var idle: Array.from({ length: bars }, (_, i) => 0.15 + 0.35 * Math.abs(Math.sin(i * 1.7) * Math.cos(i * 0.31)))
	property var levels: idle

	onRunningChanged: if (!running) levels = idle

	Process {
		running: root.running
		command: ["cava", "-p", Quickshell.shellPath("launcher/cava.conf")]
		stdout: SplitParser {
			onRead: line => root.levels = line.split(";").slice(0, root.bars).map(v => Math.max(0.1, v / 100))
		}
	}

	Row {
		anchors { right: parent.right; verticalCenter: parent.verticalCenter }
		spacing: (root.width - root.bars * Theme.px(2)) / (root.bars - 1)

		Repeater {
			model: root.bars

			Rectangle {
				required property int index
				readonly property bool played: index / root.bars < root.progress

				anchors.verticalCenter: parent.verticalCenter
				width: Theme.px(2)
				height: Math.max(Theme.px(3), root.height * (root.levels[index] ?? 0.1))
				radius: width / 2
				color: played ? Theme.accent : Theme.textDim
				opacity: played ? 1 : 0.55
			}
		}
	}
}
