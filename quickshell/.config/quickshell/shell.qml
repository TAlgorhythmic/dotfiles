import Quickshell
import Quickshell.Io
import QtQuick
import "launcher"
import "search"
import "sessions"
import "tablet"
import "llama"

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

	// qs ipc call tablet toggle|open|close
	IpcHandler {
		target: "tablet"
		function toggle(): void { tablet.shown = !tablet.shown }
		function open(): void { tablet.shown = true }
		function close(): void { tablet.shown = false }
	}

	TabletAudio {
		id: tablet
		onCloseRequested: shown = false
	}

	// qs ipc call search toggle|open|close
	IpcHandler {
		target: "search"
		function toggle(): void { search.shown = !search.shown }
		function open(): void { search.shown = true }
		function close(): void { search.shown = false }
	}

	WebSearch {
		id: search
		onCloseRequested: shown = false
	}

	// qs ipc call llama toggle|open|close
	IpcHandler {
		target: "llama"
		function toggle(): void { llama.shown = !llama.shown }
		function open(): void { llama.shown = true }
		function close(): void { llama.shown = false }
	}

	LlamaPanel {
		id: llama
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
