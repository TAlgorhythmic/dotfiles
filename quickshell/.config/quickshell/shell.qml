import Quickshell
import Quickshell.Io
import QtQuick
import "launcher"

ShellRoot {
	id: root
	property bool shown: false

	// qs ipc call launcher toggle|open|close
	IpcHandler {
		target: "launcher"
		function toggle(): void { root.shown = !root.shown }
		function open(): void { root.shown = true }
		function close(): void { root.shown = false }
	}

	Variants {
		model: Quickshell.screens

		Launcher {
			shown: root.shown
			onCloseRequested: root.shown = false
		}
	}
}
