pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
	id: root
	property var sessions: []   // { name, age, exited }, last used first

	function refresh(): void { lister.running = true }

	// Attaches to the session, creating it in `folder` if it doesn't exist.
	function open(name: string, folder: string): void {
		usage.openedAt = Object.assign({}, usage.openedAt, { [name]: Math.floor(Date.now() / 1000) })
		usageFile.writeAdapter()
		Quickshell.execDetached(["ghostty", `--working-directory=${folder}`, "-e", "zellij", "attach", "--create", name])
	}

	function lastUsed(name: string, indexed: var): real {
		return Math.max(indexed[name] ?? 0, usage.openedAt[name] ?? 0)
	}

	function parse(output: string): var {
		const indexed = {}
		const found = []
		for (const line of output.split("\n")) {
			const entry = line.match(/^(\d+)\t(.+)$/)
			if (entry) { indexed[entry[2]] = Number(entry[1]); continue }

			const session = line.match(/^(.+) \[Created (\S+).* ago\](.*)$/)
			if (session) found.push({
				name: session[1],
				age: session[2].replace(/(year|month|day)s?/, unit => unit.startsWith("month") ? "mo" : unit[0]),
				exited: session[3].includes("EXITED")
			})
		}
		return found.sort((a, b) => lastUsed(b.name, indexed) - lastUsed(a.name, indexed))
	}

	// Zellij doesn't count attaching to a running session as use, so record it here.
	FileView {
		id: usageFile
		path: Quickshell.statePath("zellij-usage.json")
		blockLoading: true
		printErrors: false
		JsonAdapter { id: usage; property var openedAt: ({}) }
	}

	// `zellij ls` has no last-used time; it only lives in zellij's internal session index.
	Process {
		id: lister
		command: ["sh", "-c", `
			sqlite3 -readonly ~/.cache/zellij/contract_version_1/session_index.sqlite \
				"select last_used_at || char(9) || name from sessions"
			zellij list-sessions --no-formatting`]
		stdout: StdioCollector { onStreamFinished: root.sessions = root.parse(text) }
	}
}
