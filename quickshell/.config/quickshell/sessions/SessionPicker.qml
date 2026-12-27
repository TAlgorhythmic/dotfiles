import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../launcher"

// Zellij sessions as projects. The text field searches them or, after Ctrl+N,
// takes the folder in which to create a new one.
PanelWindow {
	id: root
	property bool shown: false
	property bool creating: false
	property int current: 0         // -1: no row, the typed folder itself is the target
	property var folders: []        // names of the subfolders of parentFolder
	property string error
	signal closeRequested()

	readonly property string typed: input.text
	readonly property string typedParent: typed.slice(0, typed.lastIndexOf("/") + 1)
	readonly property string typedName: typed.slice(typedParent.length)
	readonly property string parentFolder: creating ? expand(typedParent) : ""

	readonly property var rows: creating ? folderRows() : sessionRows()
	readonly property var selected: rows[current] ?? null
	readonly property string targetFolder: selected?.folder ?? expand(typed)
	readonly property string targetName: targetFolder.split("/").filter(Boolean).pop() ?? ""

	property real progress: shown ? 1 : 0
	Behavior on progress { NumberAnimation { duration: Theme.revealMs; easing.type: Easing.OutCubic } }

	function expand(path: string): string {
		const home = Quickshell.env("HOME")
		if (path.startsWith("/")) return path
		return path === "~" ? home : `${home}/${path.replace(/^~\//, "")}`
	}

	function tint(index: int): color { return Theme.pastels[index % Theme.pastels.length] }

	function sessionRows(): var {
		const query = typed.toLowerCase()
		const sessions = Zellij.sessions.map((session, index) => ({
			icon: "\uEBEB",
			label: session.name,
			detail: session.exited ? "Exited" : `Created ${session.age} ago`,
			tint: tint(index),
			filled: !session.exited
		})).filter(row => row.label.toLowerCase().includes(query))
		return [...sessions, { icon: "\u{F0415}", label: "New session", detail: "Choose a folder", tint: Theme.text, filled: false, isNew: true }]
	}

	function folderRows(): var {
		const prefix = typedName.toLowerCase()
		const matches = folders
			.filter(name => name.toLowerCase().startsWith(prefix) && (prefix.startsWith(".") || !name.startsWith(".")))
			.sort((a, b) => (b === typedName) - (a === typedName) || a.localeCompare(b))
			.map((name, index) => ({ icon: "\u{F0256}", label: name, detail: "", tint: tint(index), filled: true, folder: parentFolder + name }))
		if (typedName && !folders.includes(typedName))
			matches.push({ icon: "\u{F0415}", label: typedName, detail: "New folder", tint: Theme.text, filled: false, folder: expand(typed), isNew: true })
		return matches
	}

	function setMode(create: bool): void {
		creating = create
		input.text = create ? "~/" : ""
		resetSelection()
	}

	function resetSelection(): void {
		current = creating && /(^|\/)$/.test(input.text) ? -1 : 0   // not typedName: its binding is still stale in onTextChanged
		error = ""
		list.positionViewAtBeginning()
	}

	function move(step: int): void {
		if (!rows.length) return
		current = step < 0 && current <= 0 ? rows.length - 1 : (current + step) % rows.length
		list.positionViewAtIndex(current, ListView.Contain)
	}

	function complete(): void {
		if (!creating) return
		if (!selected) move(1)
		else if (!selected.isNew) input.text = typedParent + selected.label + "/"
	}

	function accept(): void {
		if (creating) {
			if (targetName && targetName !== "." && targetName !== "..") folderCreator.create(targetName, targetFolder)
		} else if (selected.isNew) {
			setMode(true)
		} else {
			Zellij.open(selected.label, Quickshell.env("HOME"))
			closeRequested()
		}
	}

	onShownChanged: {
		if (!shown) return
		screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
		Zellij.refresh()
		setMode(false)
		input.forceActiveFocus()
	}

	onParentFolderChanged: {
		folders = []
		if (parentFolder) folderLister.exec(["find", "-L", parentFolder, "-mindepth", "1", "-maxdepth", "1", "-type", "d", "-printf", "%f\\n"])
	}

	Process {
		id: folderLister
		stdout: StdioCollector { onStreamFinished: root.folders = text.split("\n").filter(Boolean) }
	}

	Process {
		id: folderCreator
		property string name
		property string folder

		function create(name: string, folder: string): void {
			if (running) return
			folderCreator.name = name
			folderCreator.folder = folder
			exec(["mkdir", "-p", "--", folder])
		}

		onExited: exitCode => {
			if (exitCode !== 0) {
				root.error = `Can't create ${folder}`
				return
			}
			Zellij.open(name, folder)
			root.closeRequested()
		}
	}

	visible: shown || progress > 0
	color: "transparent"
	exclusionMode: ExclusionMode.Ignore
	anchors { left: true; right: true; top: true; bottom: true }

	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "sessions"
	WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	BackgroundEffect.blurRegion: Region { item: root.contentItem }

	Rectangle {
		anchors.fill: parent
		color: Theme.scrim
		opacity: root.progress
	}

	Column {
		anchors.horizontalCenter: parent.horizontalCenter
		y: parent.height * 0.15 + (1 - root.progress) * Theme.px(12)
		width: Theme.px(580)
		opacity: root.progress

		Item {
			width: parent.width
			height: Theme.px(70)
			clip: true

			TextInput {
				id: input
				anchors { fill: parent; leftMargin: Theme.px(14); rightMargin: Theme.px(14) }
				verticalAlignment: TextInput.AlignVCenter
				focus: true
				color: Theme.text
				selectionColor: Theme.accent
				selectedTextColor: Theme.accentInk
				font { family: "Inter Display ExtraLight"; pixelSize: Theme.px(41) }

				onTextChanged: root.resetSelection()

				Keys.onPressed: event => {
					switch (event.key) {
					case Qt.Key_Escape: root.creating ? root.setMode(false) : root.closeRequested(); break
					case Qt.Key_Up: root.move(-1); break
					case Qt.Key_Down: root.move(1); break
					case Qt.Key_Tab: root.complete(); break
					case Qt.Key_Backtab: break
					case Qt.Key_Return:
					case Qt.Key_Enter: root.accept(); break
					case Qt.Key_N:
						if (!(event.modifiers & Qt.ControlModifier)) return
						if (!root.creating) root.setMode(true)
						break
					default: return
					}
					event.accepted = true
				}

				// Placeholder, or the rest of the selected folder's name.
				Text {
					x: input.contentWidth
					anchors.verticalCenter: parent.verticalCenter
					text: root.creating ? (root.selected?.label.slice(root.typedName.length) ?? "") : input.text ? "" : "Sessions"
					textFormat: Text.PlainText
					color: Theme.textDim
					opacity: 0.8
					font: input.font
				}
			}
		}

		Rectangle { width: parent.width; height: 1; color: Theme.hairline }

		Item { width: 1; height: Theme.px(20) }

		Item {
			visible: root.creating
			width: parent.width
			height: Theme.px(66)

			Text {
				id: nameCaption
				anchors { left: parent.left; leftMargin: Theme.px(14); top: parent.top; topMargin: Theme.px(14) }
				text: Zellij.sessions.some(session => session.name === root.targetName) ? "Opens existing session" : "Session name"
				color: Theme.textDim
				font { family: Theme.font; pixelSize: Theme.px(15) }
			}

			Text {
				anchors { left: nameCaption.right; leftMargin: Theme.px(16); right: parent.right; rightMargin: Theme.px(25); baseline: nameCaption.baseline }
				horizontalAlignment: Text.AlignRight
				elide: Text.ElideRight
				text: root.targetName
				textFormat: Text.PlainText
				color: Theme.accent
				font { family: Theme.font; pixelSize: Theme.px(18) }
			}
		}

		ListView {
			id: list
			width: parent.width
			height: Math.min(contentHeight, Theme.px(7 * 71))
			spacing: Theme.px(5)
			clip: true
			boundsBehavior: Flickable.StopAtBounds
			model: root.rows

			delegate: PickerRow {
				required property var modelData
				required property int index

				width: list.width
				icon: modelData.icon
				label: modelData.label
				detail: modelData.detail
				tint: modelData.tint
				filled: modelData.filled
				selected: index === root.current
				onClicked: {
					root.current = index
					root.accept()
				}
			}
		}

		Text {
			leftPadding: Theme.px(14)
			topPadding: Theme.px(22)
			text: root.error || (root.creating ? "Tab to complete · Enter to create · Esc to go back" : "Enter to open · Ctrl N for a new session")
			color: root.error ? Theme.danger : Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(15) }
		}
	}
}
