import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../launcher"

// llama-swap's models: load, unload, pause and follow their logs.
PanelWindow {
	id: root

	property bool shown: false
	property int current: 0
	property real now: Date.now()
	signal closeRequested()

	readonly property var models: LlamaSwap.offline ? [] : LlamaSwap.models
	readonly property var selected: models[current] ?? null
	readonly property string selectedStatus: selected ? LlamaSwap.status(selected) : ""
	readonly property int runningCount: models.filter(model => model.state === "ready").length

	readonly property var actions: LlamaSwap.offline
		? [{ label: "Start llama-swap", key: "Enter", run: accept }]
		: [
			{ label: ({ ready: "Unload", starting: "Cancel", waiting: "Cancel", stopping: "Stopping…", paused: "Resume", failed: "Retry" })[selectedStatus] ?? "Load", key: "Enter", run: accept },
			{ label: "Log", key: "Ctrl L", run: openLog },
			{ label: "Unload all", key: "Ctrl U", run: LlamaSwap.unloadAll },
			{ label: LlamaSwap.paused ? "Resume all" : "Pause all", key: "Ctrl P", run: togglePause },
			{ label: "Stop server", key: "Ctrl S", run: LlamaSwap.stopService }
		]

	function tint(status: string): color {
		switch (status) {
		case "ready": return Theme.pastels[2]
		case "starting":
		case "waiting":
		case "stopping": return Theme.pastels[3]
		case "failed": return Theme.pastels[1]
		default: return Theme.textDim
		}
	}

	function icon(model: var, status: string): string {
		if (status === "failed") return "\u{F0205}"
		if (status === "paused") return "\u{F03E4}"
		if (model.capabilities?.embeddings || model.capabilities?.reranker) return "\u{F104A}"
		if (model.capabilities?.audio_transcriptions) return "\u{F036E}"
		if (/code/i.test(model.name + model.id)) return "\u{F0174}"
		return model.capabilities?.vision ? "\u{F06D0}" : "\u{F0365}"
	}

	function detail(model: var, status: string): string {
		switch (status) {
		case "ready": return `Running · ${duration((now - model.readyAt) / 1000)}`
		case "starting": return model.loadingProgress === undefined ? "Loading…" : `Loading ${Math.round(model.loadingProgress * 100)}%`
		case "waiting": return "Waiting"
		case "stopping": return "Stopping…"
		case "failed": return "Failed to start"
		case "paused": return "Paused"
		default: return "Stopped"
		}
	}

	function description(model: var): string {
		const context = model.context_length
		const ttl = LlamaSwap.ttls[model.id]
		return [
			context ? `${Math.round(context / (context % 1024 ? 1000 : 1024))}K context` : "",
			ttl > 0 ? `Unloads after ${duration(ttl)} idle` : ""
		].filter(Boolean).join(" · ")
	}

	function duration(seconds: real): string {
		const minutes = Math.floor(seconds / 60)
		if (minutes < 1) return `${Math.max(Math.floor(seconds), 0)} s`
		return minutes < 60 ? `${minutes} min` : `${Math.floor(minutes / 60)} h ${minutes % 60} min`
	}

	function move(step: int): void {
		if (!models.length) return
		current = (current + step + models.length) % models.length
		list.positionViewAtIndex(current, ListView.Contain)
	}

	function accept(): void {
		if (LlamaSwap.offline) return LlamaSwap.startService()
		if (!selected) return
		switch (selectedStatus) {
		case "stopped":
		case "failed": LlamaSwap.load(selected.id); break
		case "paused": LlamaSwap.resume(selected.id); break
		case "stopping": break
		default: LlamaSwap.unload(selected.id)
		}
	}

	function openLog(): void {
		if (!selected) return
		Quickshell.execDetached(["ghostty", "-e", "curl", "-sN", `${LlamaSwap.url}/logs/stream/${selected.id}`])
		closeRequested()
	}

	function togglePause(): void { LlamaSwap.paused ? LlamaSwap.resume("") : LlamaSwap.pauseAll() }

	onModelsChanged: if (models.length) current = Math.min(current, models.length - 1)

	onShownChanged: {
		LlamaSwap.active = shown
		if (!shown) return
		screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
		current = 0
		keys.forceActiveFocus()
	}

	Timer {
		interval: 1000
		repeat: true
		running: root.shown
		triggeredOnStart: true
		onTriggered: root.now = Date.now()
	}

	visible: shown
	color: "transparent"
	exclusionMode: ExclusionMode.Ignore
	anchors { left: true; right: true; top: true; bottom: true }

	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "llama"
	WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	BackgroundEffect.blurRegion: Region { item: root.contentItem }

	Rectangle {
		id: keys
		anchors.fill: parent
		color: Theme.scrim
		focus: true

		Keys.onPressed: event => {
			const ctrl = event.modifiers & Qt.ControlModifier
			switch (event.key) {
			case Qt.Key_Escape: root.closeRequested(); break
			case Qt.Key_Up: root.move(-1); break
			case Qt.Key_Down: root.move(1); break
			case Qt.Key_Return:
			case Qt.Key_Enter: if (!event.isAutoRepeat) root.accept(); break
			case Qt.Key_L:
				if (!ctrl) return
				root.openLog()
				break
			case Qt.Key_U:
				if (!ctrl) return
				LlamaSwap.unloadAll()
				break
			case Qt.Key_P:
				if (!ctrl) return
				root.togglePause()
				break
			case Qt.Key_S:
				if (!ctrl) return
				LlamaSwap.stopService()
				break
			default: return
			}
			event.accepted = true
		}
	}

	Column {
		id: column
		anchors.horizontalCenter: parent.horizontalCenter
		y: parent.height * 0.11
		width: Theme.px(640)

		Item {
			width: parent.width
			height: Theme.px(70)

			Text {
				anchors { left: parent.left; leftMargin: Theme.px(14); verticalCenter: parent.verticalCenter }
				text: "Models"
				color: Theme.textDim
				font { family: "Inter Display ExtraLight"; pixelSize: Theme.px(41) }
			}

			Text {
				anchors { right: parent.right; rightMargin: Theme.px(25); verticalCenter: parent.verticalCenter }
				text: LlamaSwap.offline ? "llama-swap is stopped" : LlamaSwap.paused ? "Paused" : root.runningCount ? `${root.runningCount} running` : "None running"
				color: root.runningCount ? Theme.pastels[2] : Theme.textDim
				font { family: Theme.font; pixelSize: Theme.px(15) }
			}
		}

		Rectangle { width: parent.width; height: 1; color: Theme.hairline }

		Item { width: 1; height: Theme.px(20) }

		ListView {
			id: list
			width: parent.width
			height: Math.min(contentHeight, root.height - column.y - y - Theme.px(110))
			spacing: Theme.px(5)
			clip: true
			boundsBehavior: Flickable.StopAtBounds
			model: root.models.length   // a count, so that updates don't recreate the rows

			delegate: ModelRow {
				required property int index
				readonly property var entry: root.models[index] ?? { id: "", name: "", state: "stopped" }

				width: list.width
				status: LlamaSwap.status(entry)
				icon: root.icon(entry, status)
				label: entry.name || entry.id
				detail: root.detail(entry, status)
				description: root.description(entry)
				progress: entry.loadingProgress ?? -1
				tint: root.tint(status)
				selected: index === root.current
				onClicked: root.current = index
				onDoubleClicked: root.accept()
			}
		}

		Item { width: 1; height: root.models.length ? Theme.px(20) : 0 }

		Row {
			spacing: Theme.px(4)

			Repeater {
				model: root.actions

				Rectangle {
					id: button
					required property var modelData
					required property int index

					width: buttonLabel.width + Theme.px(26)
					height: Theme.px(46)
					radius: height / 2
					color: index === 0 ? Theme.selection : buttonArea.containsMouse ? Theme.hover : "transparent"

					Row {
						id: buttonLabel
						anchors.centerIn: parent
						spacing: Theme.px(9)

						Text {
							id: actionText
							text: button.modelData.label
							color: Theme.text
							font { family: Theme.font; pixelSize: Theme.px(15) }
						}

						Text {
							anchors.baseline: actionText.baseline
							text: button.modelData.key
							color: Theme.textDim
							font { family: Theme.font; pixelSize: Theme.px(13) }
						}
					}

					MouseArea {
						id: buttonArea
						anchors.fill: parent
						hoverEnabled: true
						cursorShape: Qt.PointingHandCursor
						onClicked: button.modelData.run()
					}
				}
			}
		}
	}
}
