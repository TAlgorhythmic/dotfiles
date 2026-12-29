import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
	id: win

	WlrLayershell.namespace: "launcher"

	required property var modelData
	property bool shown: false
	signal closeRequested()

	// One linear 0..1 progress drives the backdrop fade and every section's staggered reveal.
	readonly property int sections: 7
	readonly property int totalMs: Theme.revealMs + (sections - 1) * Theme.staggerMs
	property real progress: shown ? 1 : 0
	Behavior on progress { NumberAnimation { duration: win.totalMs } }

	property bool listOpen: false
	property string listKind: "wifi"
	property real listProgress: listOpen ? 1 : 0
	Behavior on listProgress { NumberAnimation { duration: Theme.listMs; easing.type: Easing.OutCubic } }

	function stage(order: int): real {
		const t = Math.min(Math.max((progress * totalMs - order * Theme.staggerMs) / Theme.revealMs, 0), 1)
		return 1 - Math.pow(1 - t, 3)
	}

	function openList(kind: string): void {
		listKind = kind
		listOpen = true
	}

	function closeList(): void {
		listOpen = false
		content.forceActiveFocus()
	}

	onShownChanged: {
		listOpen = false
		if (shown) content.forceActiveFocus()
	}

	screen: modelData
	visible: shown || progress > 0
	color: "transparent"
	exclusionMode: ExclusionMode.Ignore
	anchors { left: true; right: true; top: true; bottom: true }

	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "launcher"
	WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	BackgroundEffect.blurRegion: Region { item: win.contentItem }

	Rectangle {
		anchors.fill: parent
		color: Theme.scrim
		opacity: Math.min(win.progress * win.totalMs / Theme.fadeMs, 1)
	}

	Item {
		id: content
		readonly property real columnWidth: Theme.px(360)
		readonly property real columnGap: Theme.px(390)   // from the screen centre to each side column

		anchors.fill: parent
		focus: true

		Keys.onPressed: event => {
			switch (event.key) {
			case Qt.Key_Escape: win.closeRequested(); break
			case Qt.Key_Left: media.player?.previous(); break
			case Qt.Key_Right: media.player?.next(); break
			case Qt.Key_Space: media.player?.togglePlaying(); break
			default: return
			}
			event.accepted = true
		}

		MediaPanel {
			id: media
			x: parent.width / 2 - content.columnGap - width
			y: Theme.px(92)
			width: content.columnWidth
			reveal: win.stage(0)
			dim: win.listProgress
			active: win.shown
		}

		ClockRing {
			id: ring
			anchors.horizontalCenter: parent.horizontalCenter
			y: Theme.px(160)
			reveal: win.stage(1)
			dim: win.listProgress
			dimOpacity: 0.05
			active: win.shown
		}

		Sliders {
			x: parent.width / 2 + content.columnGap
			y: Theme.px(92)
			width: content.columnWidth
			reveal: win.stage(2)
			dim: win.listProgress
			active: win.shown
		}

		Stats {
			x: media.x
			y: Theme.px(770)
			width: content.columnWidth
			reveal: win.stage(3)
			dim: win.listProgress
			active: win.shown
		}

		WeekStrip {
			anchors { horizontalCenter: parent.horizontalCenter; top: ring.bottom; topMargin: Theme.px(12) }
			now: ring.now
			reveal: win.stage(4)
			dim: win.listProgress
		}

		Toggles {
			x: parent.width / 2 + content.columnGap
			y: Theme.px(776)
			width: content.columnWidth
			reveal: win.stage(5)
			dim: win.listProgress
			active: win.shown
			onOpenList: kind => win.openList(kind)
		}

		PowerButtons {
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.px(56) }
			reveal: win.stage(6)
			dim: win.listProgress
			active: win.shown
			onTriggered: win.closeRequested()
		}

		DeviceList {
			anchors.centerIn: ring
			kind: win.listKind
			open: win.listOpen
			progress: win.listProgress
			onCloseRequested: win.closeList()
		}
	}
}
