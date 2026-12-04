pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wi-Fi through iwd: state is read over D-Bus as JSON (busctl), actions go
// through busctl, or iwctl when a new network needs a passphrase.
Singleton {
	id: root
	property string device          // e.g. wlan0
	property string devicePath      // iwd's Device and Station share this object path
	property bool powered: false
	property string ssid
	readonly property bool connected: ssid !== ""
	property var networks: []       // [{ name, path, secured, known, connected, signal (0..4) }], strongest first
	property string pending         // network being connected to
	property string error
	property var found: ({})        // Network objects by path, between the two queries

	function refresh(scan: bool): void {
		if (scan && devicePath) Quickshell.execDetached(["busctl", "--system", "call", "net.connman.iwd", devicePath, "net.connman.iwd.Station", "Scan"])
		objects.running = true
	}

	function connect(network: var, passphrase: string): void {
		pending = network.name
		run(passphrase
			? ["iwctl", "--passphrase", passphrase, "station", device, "connect", network.name]
			: ["busctl", "--system", "call", "net.connman.iwd", network.path, "net.connman.iwd.Network", "Connect"])
	}

	function disconnect(): void {
		run(["busctl", "--system", "call", "net.connman.iwd", devicePath, "net.connman.iwd.Station", "Disconnect"])
	}

	function setPowered(on: bool): void {
		run(["busctl", "--system", "set-property", "net.connman.iwd", devicePath, "net.connman.iwd.Device", "Powered", "b", String(on)])
	}

	function run(command: var): void {
		if (action.running) return
		error = ""
		action.command = command
		action.running = true
	}

	Process {
		id: objects
		command: ["busctl", "--system", "--json=short", "call", "net.connman.iwd", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"]
		stdout: StdioCollector {
			onStreamFinished: {
				const found = {}
				let station = null
				for (const [path, ifaces] of Object.entries(JSON.parse(text).data[0])) {
					const dev = ifaces["net.connman.iwd.Device"]
					if (dev?.Mode?.data === "station") {
						root.device = dev.Name.data
						root.devicePath = path
						root.powered = dev.Powered.data
						station = ifaces["net.connman.iwd.Station"] ?? null
					}
					const net = ifaces["net.connman.iwd.Network"]
					if (net) found[path] = { name: net.Name.data, path, secured: net.Type.data !== "open", known: !!net.KnownNetwork, connected: net.Connected.data, signal: 0 }
				}
				root.ssid = found[station?.ConnectedNetwork?.data]?.name ?? ""
				root.found = found
				if (station) ordered.running = true
				else root.networks = []
			}
		}
	}

	Process {
		id: ordered
		command: ["busctl", "--system", "--json=short", "call", "net.connman.iwd", root.devicePath, "net.connman.iwd.Station", "GetOrderedNetworks"]
		stdout: StdioCollector {
			onStreamFinished: {
				// Signal comes in 100 * dBm: about -55 dBm is full strength, -90 dBm none.
				root.networks = JSON.parse(text).data[0]
					.filter(([path]) => root.found[path])
					.map(([path, signal]) => Object.assign(root.found[path], { signal: Math.min(Math.max(Math.round((signal / 100 + 90) / 8), 0), 4) }))
			}
		}
	}

	Process {
		id: action
		stdout: StdioCollector { id: actionOut }
		stderr: StdioCollector { id: actionErr }
		onExited: code => {
			root.error = code === 0 ? "" : (actionErr.text + actionOut.text).replace(/\x1b\[[0-9;]*m/g, "").trim() || "Failed"
			root.pending = ""
			root.refresh(false)
		}
	}
}
