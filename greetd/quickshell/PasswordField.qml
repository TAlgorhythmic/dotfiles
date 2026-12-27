import QtQuick

Rectangle {
	id: root
	property bool failed: false
	property bool busy: false
	signal submitted(password: string)
	signal edited()

	function clear() { input.clear() }
	function submit() { if (!busy) submitted(input.text) }

	implicitWidth: 318
	implicitHeight: 50
	radius: height / 2
	color: Theme.panel
	border { width: 1; color: failed ? Theme.error : Theme.hairline }

	TextInput {
		id: input
		anchors {
			left: parent.left; leftMargin: 24
			right: submitButton.left; rightMargin: 10
			verticalCenter: parent.verticalCenter
		}
		focus: true
		readOnly: root.busy
		clip: true
		echoMode: TextInput.Password
		color: Theme.text
		font { family: Theme.font; pixelSize: 15 }
		onTextEdited: root.edited()
		onAccepted: root.submit()

		Label {
			visible: !input.text
			text: "Password"
			size: 15
			color: Theme.textDim
		}
	}

	Rectangle {
		id: submitButton
		anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
		width: 39
		height: width
		radius: width / 2
		color: submitArea.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
		opacity: root.busy ? 0.5 : 1

		Icon {
			anchors.centerIn: parent
			path: "M5 12h14 M12 5l7 7-7 7"
			size: 18
			color: Theme.accentInk
		}

		MouseArea {
			id: submitArea
			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: root.submit()
		}
	}
}
