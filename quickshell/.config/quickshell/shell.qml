import Quickshell
import Quickshell.Io
import QtQuick
import "launcher"
import "sessions"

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

	// qs ipc call sessions toggle|open|close
	IpcHandler {
		target: "sessions"
		function toggle(): void { picker.shown = !picker.shown }
		function open(): void { picker.shown = true }
		function close(): void { picker.shown = false }
	}

	SessionPicker {
		id: picker
		onCloseRequested: shown = false
	}

	Variants {
		model: Quickshell.screens

		Launcher {
			shown: root.shown
			onCloseRequested: root.shown = false
		}
	}
}
