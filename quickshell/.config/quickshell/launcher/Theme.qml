pragma Singleton
import QtQuick
import Quickshell

Singleton {
	readonly property color accent: "#9FD0E0"
	readonly property color accentInk: "#10181C"
	readonly property color text: "#E6E4DF"
	readonly property color textDim: "#A3A29E"
	readonly property color hairline: Qt.rgba(1, 1, 1, 0.14)
	readonly property color hover: Qt.rgba(1, 1, 1, 0.06)
	readonly property color selection: Qt.rgba(1, 1, 1, 0.14)
	readonly property list<color> pastels: [accent, "#E3B0CB", "#A9D8B8", "#E8D5A0"]
	readonly property color danger: "#E8A6A0"
	readonly property color scrim: Qt.rgba(0.02, 0.04, 0.06, 0.55)

	readonly property string font: "Inter"
	readonly property string iconFont: "Symbols Nerd Font"
	readonly property var locale: Qt.locale("en_GB")

	// Designed at 1080 px of screen height; px() scales a design value to the screen.
	readonly property real unit: (Quickshell.screens[0]?.height ?? 1080) / 1080
	function px(v: real): real { return v * unit }

	readonly property int fadeMs: 200
	readonly property int revealMs: 260
	readonly property int staggerMs: 30
	readonly property int listMs: 220
}
