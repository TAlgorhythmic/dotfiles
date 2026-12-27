import QtQuick
import Quickshell
import Quickshell.Wayland

Variants {
	model: Quickshell.screens

	PanelWindow {
		id: window
		required property ShellScreen modelData
		readonly property bool isMain: modelData === Quickshell.screens[0]

		screen: modelData
		color: "black"
		exclusionMode: ExclusionMode.Ignore
		anchors { top: true; bottom: true; left: true; right: true }
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: isMain ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

		Background { anchors.fill: parent }

		Loader {
			anchors.fill: parent
			active: window.isMain
			focus: true
			sourceComponent: Login { focus: true }
		}
	}
}
