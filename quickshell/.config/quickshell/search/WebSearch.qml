import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../launcher"
import "../sessions"

// Web search through Tavily: recent searches first, then an answer and its sources.
PanelWindow {
	id: root

	WlrLayershell.namespace: "search"

	property bool shown: false
	property int topicIndex: 0
	property bool deep: false
	property int current: -1        // -1: no row, Enter runs the typed search
	property string notice
	signal closeRequested()

	readonly property var topics: ["General", "News", "Finance"]
	readonly property bool hasResults: Tavily.response !== null
	readonly property var rows: hasResults ? Tavily.response.results.map(resultRow) : Tavily.history.map(historyRow)

	function resultRow(result: var): var {
		const host = result.url.replace(/^\w+:\/\/(www\.)?/, "").split(/[\/?#:]/)[0]
		const initial = siteName(host)[0].toUpperCase()
		return {
			icon: initial,
			label: result.title || result.url,
			detail: host,
			description: result.content.replace(/\s+/g, " "),
			tint: Theme.pastels[initial.charCodeAt(0) % Theme.pastels.length],
			url: result.url
		}
	}

	// en.wikipedia.org -> wikipedia, news.bbc.co.uk -> bbc
	function siteName(host: string): string {
		const parts = host.split(".")
		const suffixLength = /\.(com?|org|net|gov|ac|edu)\.\w\w$/.test(host) ? 2 : 1
		return parts[Math.max(parts.length - suffixLength - 1, 0)]
	}

	function historyRow(entry: var): var {
		return { icon: "\u{F0450}", label: entry.query, detail: topics.find(topic => topic.toLowerCase() === entry.topic), description: "", tint: Theme.accent }
	}

	function resetSelection(): void {
		current = -1
		notice = ""
	}

	function move(step: int): void {
		if (!rows.length) return
		current = step < 0 && current <= 0 ? rows.length - 1 : (current + step) % rows.length
		notice = ""
		list.positionViewAtIndex(current, ListView.Contain)
	}

	function accept(): void {
		const row = rows[current]
		if (row?.url) {
			Quickshell.execDetached([Quickshell.env("BROWSER"), row.url])
			closeRequested()
			return
		}
		if (row) {
			topicIndex = topics.indexOf(row.detail)
			input.text = row.label
		}
		const query = input.text.trim()
		if (query) Tavily.search(query, topics[topicIndex].toLowerCase(), deep)
		resetSelection()
	}

	function copyLink(): void {
		Quickshell.clipboardText = rows[current].url
		notice = "Link copied"
	}

	function clearOrClose(): void {
		if (!input.text && !hasResults) {
			closeRequested()
			return
		}
		Tavily.clear()
		input.clear()
	}

	onTopicIndexChanged: resetSelection()
	onDeepChanged: resetSelection()
	onHasResultsChanged: current = hasResults && rows.length ? 0 : -1

	onShownChanged: {
		if (!shown) return
		screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
		input.forceActiveFocus()
		input.selectAll()
	}

	visible: shown
	color: "transparent"
	exclusionMode: ExclusionMode.Ignore
	anchors { left: true; right: true; top: true; bottom: true }

	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.namespace: "search"
	WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
	BackgroundEffect.blurRegion: Region { item: root.contentItem }

	Rectangle {
		anchors.fill: parent
		color: Theme.scrim
	}

	Column {
		id: column
		anchors.horizontalCenter: parent.horizontalCenter
		y: parent.height * (root.hasResults ? 0.08 : 0.24)
		width: Theme.px(727)
		scale: 0.85
		transformOrigin: Item.Top

		Item {
			width: parent.width
			height: Theme.px(80)

			Rectangle {
				id: badge
				anchors { left: parent.left; leftMargin: Theme.px(8); verticalCenter: parent.verticalCenter }
				width: Theme.px(50)
				height: width
				radius: width / 2
				color: Theme.accent

				Text {
					anchors.centerIn: parent
					text: "\u{F0349}"
					color: Theme.accentInk
					font { family: Theme.iconFont; pixelSize: Theme.px(24) }
				}
			}

			TextInput {
				id: input
				anchors { left: badge.right; leftMargin: Theme.px(18); right: parent.right; rightMargin: Theme.px(14); top: parent.top; bottom: parent.bottom }
				verticalAlignment: TextInput.AlignVCenter
				focus: true
				clip: true
				color: Theme.text
				selectionColor: Theme.accent
				selectedTextColor: Theme.accentInk
				font { family: "Inter Display ExtraLight"; pixelSize: Theme.px(38) }

				onTextChanged: root.resetSelection()

				Keys.onPressed: event => {
					const ctrl = event.modifiers & Qt.ControlModifier
					switch (event.key) {
					case Qt.Key_Escape: root.clearOrClose(); break
					case Qt.Key_Up: root.move(-1); break
					case Qt.Key_Down: root.move(1); break
					case Qt.Key_Tab: root.topicIndex = (root.topicIndex + 1) % root.topics.length; break
					case Qt.Key_Backtab: root.topicIndex = (root.topicIndex + root.topics.length - 1) % root.topics.length; break
					case Qt.Key_Return:
					case Qt.Key_Enter: root.accept(); break
					case Qt.Key_D:
						if (!ctrl) return
						root.deep = !root.deep
						break
					case Qt.Key_C:
						if (!ctrl || input.selectedText || !root.rows[root.current]?.url) return
						root.copyLink()
						break
					default: return
					}
					event.accepted = true
				}

				Text {
					anchors.verticalCenter: parent.verticalCenter
					visible: !input.text
					text: "Search the web"
					color: Theme.textDim
					opacity: 0.8
					font: input.font
				}
			}
		}

		Rectangle { width: parent.width; height: 1; color: Theme.hairline }

		Item { width: 1; height: Theme.px(20) }

		Item {
			width: parent.width
			height: Theme.px(46)

			Row {
				spacing: Theme.px(4)

				Repeater {
					model: root.topics

					Rectangle {
						id: tab
						required property string modelData
						required property int index
						readonly property bool selected: index === root.topicIndex

						width: tabLabel.width + Theme.px(42)
						height: Theme.px(46)
						radius: height / 2
						color: selected ? Theme.selection : tabArea.containsMouse ? Theme.hover : "transparent"

						Text {
							id: tabLabel
							anchors.centerIn: parent
							text: tab.modelData
							color: tab.selected ? Theme.text : Theme.textDim
							font { family: Theme.font; pixelSize: Theme.px(16) }
						}

						MouseArea {
							id: tabArea
							anchors.fill: parent
							hoverEnabled: true
							cursorShape: Qt.PointingHandCursor
							onClicked: root.topicIndex = tab.index
						}
					}
				}
			}

			Row {
				id: deepToggle
				anchors { right: parent.right; rightMargin: Theme.px(16); verticalCenter: parent.verticalCenter }
				spacing: Theme.px(11)

				Text {
					text: "Deep search"
					color: root.deep ? Theme.accent : Theme.text
					font { family: Theme.font; pixelSize: Theme.px(16) }
				}

				Rectangle {
					anchors.verticalCenter: parent.verticalCenter
					width: Theme.px(11)
					height: width
					radius: width / 2
					color: root.deep ? Theme.accent : "transparent"
					border { width: Theme.px(1.2); color: root.deep ? Theme.accent : Theme.textDim }
				}
			}

			MouseArea {
				anchors { fill: deepToggle; margins: -Theme.px(8) }
				cursorShape: Qt.PointingHandCursor
				onClicked: root.deep = !root.deep
			}
		}

		Item { width: 1; height: Theme.px(22) }

		Text {
			visible: text !== ""
			width: parent.width
			leftPadding: Theme.px(14)
			rightPadding: Theme.px(14)
			bottomPadding: Theme.px(22)
			text: Tavily.response?.answer ?? ""
			textFormat: Text.PlainText
			wrapMode: Text.Wrap
			maximumLineCount: 9
			elide: Text.ElideRight
			lineHeight: Theme.px(31)
			lineHeightMode: Text.FixedHeight
			color: Theme.text
			font { family: "Inter Light"; pixelSize: Theme.px(20) }
		}

		ListView {
			id: list
			visible: !Tavily.searching
			width: parent.width
			height: Math.min(contentHeight, (root.height - column.y) / column.scale - y - Theme.px(90))
			spacing: Theme.px(5)
			clip: true
			boundsBehavior: Flickable.StopAtBounds
			model: root.rows

			delegate: PickerRow {
				required property var modelData
				required property int index

				width: list.width
				icon: modelData.icon
				iconFont: root.hasResults ? Theme.font : Theme.iconFont
				label: modelData.label
				detail: modelData.detail
				description: modelData.description
				tint: modelData.tint
				filled: root.hasResults
				selected: index === root.current
				onClicked: {
					root.current = index
					root.accept()
				}
			}
		}

		Text {
			width: parent.width
			leftPadding: Theme.px(14)
			topPadding: Theme.px(22)
			wrapMode: Text.Wrap
			text: root.notice || Tavily.error || (Tavily.searching ? "Searching…"
				: root.hasResults && !root.rows.length ? "No results · Esc to clear"
				: root.hasResults && root.current >= 0 ? "Enter to open · Ctrl C to copy the link · Esc to clear"
				: "Enter to search · Tab to change topic · Ctrl D for deep search")
			textFormat: Text.PlainText
			color: Tavily.error ? Theme.danger : Theme.textDim
			font { family: Theme.font; pixelSize: Theme.px(15) }
		}
	}
}
