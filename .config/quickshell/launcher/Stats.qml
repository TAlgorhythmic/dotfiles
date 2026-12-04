import QtQuick
import Quickshell.Io

Section {
	id: root
	property real cpu: 0
	property real memoryGb: 0
	property real temp: 0
	property int battery: -1
	property var lastCpu: null      // [idle, total] of the previous /proc/stat sample
	property string tempPath
	property string batteryPath

	implicitHeight: grid.height

	// Find the CPU sensor and battery once.
	Process {
		running: true
		command: ["sh", "-c", "t=; for f in /sys/class/hwmon/*/name; do case $(cat $f) in coretemp|k10temp|zenpower|cpu_thermal) t=${f%name}temp1_input; break;; esac; done; echo \"$t\"; ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n1"]
		stdout: StdioCollector {
			onStreamFinished: {
				const [temp, battery] = text.split("\n")
				root.tempPath = temp
				root.batteryPath = battery ? battery + "/capacity" : ""
			}
		}
	}

	Timer {
		interval: 2000
		repeat: true
		running: root.active
		triggeredOnStart: true
		onTriggered: [stat, meminfo, tempFile, batteryFile].forEach(f => f.reload())
	}

	FileView {
		id: stat
		path: "/proc/stat"
		onLoaded: {
			const fields = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
			const idle = fields[3] + fields[4]
			const total = fields.reduce((a, b) => a + b, 0)
			if (root.lastCpu) root.cpu = 1 - (idle - root.lastCpu[0]) / Math.max(1, total - root.lastCpu[1])
			root.lastCpu = [idle, total]
		}
	}

	FileView {
		id: meminfo
		path: "/proc/meminfo"
		onLoaded: {
			const kb = key => Number(text().match(new RegExp(key + ":\\s+(\\d+)"))[1])
			root.memoryGb = (kb("MemTotal") - kb("MemAvailable")) / 1048576
		}
	}

	FileView {
		id: tempFile
		path: root.tempPath
		printErrors: false
		onLoaded: root.temp = Number(text()) / 1000
	}

	FileView {
		id: batteryFile
		path: root.batteryPath
		printErrors: false
		onLoaded: root.battery = Number(text())
	}

	Grid {
		id: grid
		width: parent.width
		columns: 2
		rowSpacing: Theme.px(26)

		Stat { value: Math.round(root.cpu * 100) + "%"; label: "CPU" }
		Stat { value: root.memoryGb.toFixed(1) + " GB"; label: "MEMORY" }
		Stat { value: Math.round(root.temp) + "°"; label: "TEMP" }
		Stat { value: root.battery < 0 ? "—" : root.battery + "%"; label: "BATTERY" }
	}

	component Stat: Column {
		property string value
		property string label

		width: grid.width / 2
		spacing: Theme.px(4)

		Text {
			anchors.right: parent.right
			text: parent.value
			color: Theme.text
			font { family: Theme.font; pixelSize: Theme.px(30); weight: Font.Light; features: { "tnum": 1 } }
		}

		Text {
			anchors.right: parent.right
			text: parent.label
			color: Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Medium; letterSpacing: Theme.px(2) }
		}
	}
}
