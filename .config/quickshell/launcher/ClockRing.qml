import QtQuick
import QtQuick.Shapes

Section {
	id: root
	property date now: new Date()
	property real sweep: 0                          // seconds arc, degrees
	readonly property real radius: Theme.px(240)
	readonly property real tickRadius: Theme.px(276) // ticks are centred on this circle
	readonly property real cx: width / 2
	readonly property real cy: height / 2

	implicitWidth: Theme.px(600)
	implicitHeight: implicitWidth

	function restartSweep() {
		const ms = now.getSeconds() * 1000 + now.getMilliseconds()
		sweepAnim.stop()
		sweepAnim.from = ms / 60000 * 360
		sweepAnim.duration = 60000 - ms
		sweepAnim.start()
	}

	onActiveChanged: if (!active) sweepAnim.stop()

	Timer {
		interval: 1000
		repeat: true
		running: root.active
		triggeredOnStart: true
		onTriggered: {
			root.now = new Date()
			if (!sweepAnim.running) root.restartSweep()
		}
	}

	NumberAnimation { id: sweepAnim; target: root; property: "sweep"; to: 360 }

	Repeater {
		model: 60

		Rectangle {
			required property int index
			readonly property bool major: index % 5 === 0
			readonly property bool current: index === root.now.getMinutes()

			width: Theme.px(major ? 2.5 : current ? 2.5 : 1.2)
			height: Theme.px(major ? 30 : 11)
			radius: width / 2
			antialiasing: true
			color: current ? Theme.accent : major ? Qt.rgba(1, 1, 1, 0.8) : Qt.rgba(1, 1, 1, 0.28)
			x: root.cx - width / 2
			y: root.cy - root.tickRadius - height / 2
			transform: Rotation {
				origin.x: width / 2
				origin.y: root.tickRadius + height / 2
				angle: index * 6
			}
		}
	}

	Shape {
		anchors.fill: parent
		preferredRendererType: Shape.CurveRenderer

		ShapePath {
			fillColor: "transparent"
			strokeColor: Theme.hairline
			strokeWidth: Theme.px(1.5)
			PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.radius; radiusY: root.radius; sweepAngle: 360 }
		}

		ShapePath {
			fillColor: "transparent"
			strokeColor: Theme.accent
			strokeWidth: Theme.px(2.5)
			capStyle: ShapePath.RoundCap
			PathAngleArc { centerX: root.cx; centerY: root.cy; radiusX: root.radius; radiusY: root.radius; startAngle: -90; sweepAngle: root.sweep }
		}
	}

	Rectangle {
		readonly property real angle: (root.sweep - 90) * Math.PI / 180
		width: Theme.px(10)
		height: width
		radius: width / 2
		color: Theme.accent
		x: root.cx + root.radius * Math.cos(angle) - width / 2
		y: root.cy + root.radius * Math.sin(angle) - height / 2
	}

	Column {
		anchors.centerIn: parent
		spacing: Theme.px(4)

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: Qt.formatTime(root.now, "HH:mm")
			color: Theme.text
			font { family: Theme.font; pixelSize: Theme.px(112); weight: Font.ExtraLight; features: { "tnum": 1 } }
		}

		Text {
			anchors.horizontalCenter: parent.horizontalCenter
			text: (root.now.toLocaleDateString(Theme.locale, "dddd") + " · " + root.now.toLocaleDateString(Theme.locale, "d MMM")).toUpperCase()
			color: Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(15); weight: Font.Medium; letterSpacing: Theme.px(3) }
		}
	}
}
