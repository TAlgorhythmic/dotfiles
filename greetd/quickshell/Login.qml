import QtQuick
import Quickshell.Io
import Quickshell.Services.Greetd

Item {
	id: root
	property string password
	property string message
	property bool failed: false

	readonly property string user: passwd.text().split("\n").map(line => line.split(":")).find(fields => fields[2] === "1000")[0]
	readonly property bool busy: Greetd.state !== GreetdState.Inactive

	readonly property var sessions: [
		{ name: "Hyprland", command: ["start-hyprland"], type: "wayland" },
		{ name: "Hyprland (uwsm)", command: ["uwsm", "start", "-e", "-D", "Hyprland", "hyprland.desktop"], type: "wayland" },
		{ name: "Terminal shell", command: ["sh", "-c", "exec \"$SHELL\" -l"], type: "tty" }
	]

	function fail(reason) {
		password = ""
		field.clear()
		message = reason
		failed = true
	}

	FileView { id: passwd; path: "/etc/passwd"; blockLoading: true }

	Connections {
		target: Greetd
		function onAuthMessage(message, error, responseRequired) {
			if (responseRequired) Greetd.respond(root.password)
			else root.message = message
		}
		function onAuthFailure() { root.fail("Wrong password, try again") }
		function onError(error) { root.fail(error) }
		function onReadyToLaunch() {
			const session = root.sessions[picker.currentIndex]
			Greetd.launch(session.command, [`XDG_SESSION_TYPE=${session.type}`], true)
		}
	}

	MouseArea {
		anchors.fill: parent
		enabled: picker.open
		onClicked: picker.open = false
	}

	Rectangle {
		id: avatar
		anchors.horizontalCenter: parent.horizontalCenter
		y: parent.height * 0.42 - 170 // the login block is 340 px tall
		width: 124
		height: width
		radius: width / 2
		color: Theme.accent

		Icon {
			anchors.centerIn: parent
			path: "M8 6.5a4 4 0 1 0 8 0a4 4 0 1 0-8 0 M4.5 20a7.5 6 0 0 1 15 0"
			size: 60
			color: Theme.accentInk
		}
	}

	Label {
		id: name
		anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: avatar.bottom; verticalCenterOffset: 43 }
		text: root.user
		size: 43
		font.family: "Inter Display ExtraLight"
	}

	PasswordField {
		id: field
		anchors { horizontalCenter: parent.horizontalCenter; top: avatar.bottom; topMargin: 91 }
		focus: true
		failed: root.failed
		busy: root.busy
		onEdited: root.failed = false
		onSubmitted: password => {
			root.password = password
			root.failed = false
			root.message = "Logging in…"
			Greetd.createSession(root.user)
		}
	}

	Label {
		id: hint
		anchors { horizontalCenter: parent.horizontalCenter; top: field.bottom; topMargin: 10 }
		text: root.failed || root.busy ? root.message : "Enter to log in"
		color: root.failed ? Theme.error : Theme.text
	}

	PowerPanel {
		anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 36 }
	}

	SessionPicker {
		id: picker
		anchors { horizontalCenter: parent.horizontalCenter; top: field.bottom; topMargin: 38 }
		sessions: root.sessions
	}
}
