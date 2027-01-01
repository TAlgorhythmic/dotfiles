pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// llama-swap's state, pushed by its event stream while `active`.
Singleton {
	id: root
	property bool active: false
	property bool offline: false
	property var models: []
	property bool paused: false         // all models
	property var pausedModels: ({})
	property var requests: ({})         // request id -> model it is for
	property var loads: ({})            // model id -> waiting|failed, for loads started from here
	property var ttls: ({})             // model id -> idle seconds before unloading, known once loaded

	readonly property string url: "http://localhost:8000"

	function status(model: var): string {
		if (model.state !== "stopped") return model.state
		if (paused || pausedModels[model.id]) return "paused"
		const names = [model.id, ...(model.aliases ?? [])]
		if (Object.values(requests).some(name => names.includes(name))) return "waiting"
		return loads[model.id] ?? "stopped"
	}

	function setLoad(id: string, state: var): void { loads = Object.assign({}, loads, { [id]: state }) }

	function load(id: string): void {
		setLoad(id, "waiting")
		loader.createObject(root, { modelId: id })
	}

	function unload(id: string): void {
		setLoad(id, undefined)
		post(`unload/${id}`)
	}

	function unloadAll(): void {
		loads = {}
		post("unload")
	}

	function pauseAll(): void {
		loads = {}
		post("pause")
	}

	function resume(id: string): void { post(paused ? "resume" : `resume/${id}`) }

	function post(action: string): void {
		Quickshell.execDetached(["curl", "-s", "-o", "/dev/null", "-X", "POST", `${url}/api/models/${action}`])
	}

	function startService(): void { Quickshell.execDetached(["systemctl", "--user", "start", "llama-swap.service"]) }

	function stopService(): void {
		loads = {}
		Quickshell.execDetached(["systemctl", "--user", "stop", "llama-swap.service"])
	}

	function handle(type: string, data: var): void {
		offline = false
		if (type === "modelStatus") {
			models = data.filter(model => !model.peerID && !model.unlisted)
				.map(model => Object.assign(model, { readyAt: Date.now() - (model.uptimeMs ?? 0) }))
			ttlReader.running = true
		} else if (type === "pauseChanged") {
			paused = data.paused
			pausedModels = data.models
		} else if (type === "inflight") {
			const next = data.operation === "snapshot" ? {} : Object.assign({}, requests)
			for (const request of data.requests ?? (data.request ? [data.request] : [])) next[request.id] = request.model
			if (data.operation === "remove") delete next[data.id]
			requests = next
		}
	}

	onActiveChanged: stream.running = active

	Timer {
		interval: 1000
		repeat: true
		running: root.active && !stream.running
		onTriggered: stream.running = true
	}

	Process {
		id: stream
		command: ["curl", "-sN", `${root.url}/api/events`]
		stdout: SplitParser {
			onRead: line => {
				if (!line.startsWith("data:")) return
				const message = JSON.parse(line.slice(5))
				root.handle(message.type, JSON.parse(message.data))
			}
		}
		onExited: root.offline = true
	}

	Process {
		id: ttlReader
		command: ["curl", "-s", `${root.url}/running`]
		stdout: StdioCollector {
			onStreamFinished: {
				if (!text) return
				const ttls = Object.assign({}, root.ttls)
				for (const entry of JSON.parse(text).running) ttls[entry.model] = entry.ttl
				root.ttls = ttls
			}
		}
	}

	// There is no load endpoint: like llama-swap's own UI, request the model's page, which
	// answers once it is loaded. Other errors than 5xx come from the loaded model itself.
	Component {
		id: loader

		Process {
			id: load
			required property string modelId
			running: true
			command: ["curl", "-s", "-o", "/dev/null", "-w", "%{http_code}", `${root.url}/upstream/${modelId}/`]
			stdout: StdioCollector {
				onStreamFinished: {
					const code = Number(text)
					if (root.loads[load.modelId]) root.setLoad(load.modelId, code >= 500 || code === 0 ? "failed" : undefined)
					load.destroy()
				}
			}
		}
	}
}
