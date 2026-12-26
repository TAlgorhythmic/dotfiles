import QtQuick
import Quickshell.Services.Mpris

Section {
	id: root
	readonly property MprisPlayer player: {
		const players = Mpris.players.values
		return players.find(p => p.isPlaying) ?? players[0] ?? null
	}
	readonly property bool playing: player?.isPlaying ?? false

	implicitHeight: column.height

	// Mpris doesn't push position updates; poll it while visible and playing.
	Timer {
		interval: 1000
		repeat: true
		running: root.active && root.playing
		onTriggered: root.player.positionChanged()
	}

	Column {
		id: column
		width: parent.width
		spacing: Theme.px(10)

		Text {
			anchors.right: parent.right
			text: "NOW PLAYING"
			color: Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(12); weight: Font.Medium; letterSpacing: Theme.px(2.5) }
		}

		Text {
			width: parent.width
			horizontalAlignment: Text.AlignRight
			elide: Text.ElideRight
			text: root.player?.trackTitle || "Nothing playing"
			color: Theme.text
			font { family: Theme.font; pixelSize: Theme.px(22) }
		}

		Text {
			width: parent.width
			horizontalAlignment: Text.AlignRight
			elide: Text.ElideRight
			text: root.player?.trackArtist ?? ""
			color: Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(16) }
		}

		Waveform {
			width: parent.width
			height: Theme.px(40)
			running: root.active && root.playing
			progress: root.player?.lengthSupported && root.player.length > 0 ? root.player.position / root.player.length : 0
		}

		Row {
			anchors.right: parent.right
			spacing: Theme.px(16)
			enabled: root.player !== null
			opacity: enabled ? 1 : 0.4

			MediaButton { icon: "\u{F04AE}"; onClicked: root.player.previous() }
			MediaButton { icon: root.playing ? "\u{F03E4}" : "\u{F040A}"; onClicked: root.player.togglePlaying() }
			MediaButton { icon: "\u{F04AD}"; onClicked: root.player.next() }
		}
	}

	component MediaButton: Text {
		property string icon
		signal clicked()

		width: Theme.px(44)
		height: width
		horizontalAlignment: Text.AlignHCenter
		verticalAlignment: Text.AlignVCenter
		text: icon
		color: area.containsMouse ? Theme.text : Theme.textDim
		font { family: Theme.iconFont; pixelSize: Theme.px(22) }

		MouseArea {
			id: area
			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: parent.clicked()
		}
	}
}
