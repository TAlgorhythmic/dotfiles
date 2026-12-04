import QtQuick

Section {
	id: root
	property date now: new Date()
	readonly property int todayIndex: (now.getDay() + 6) % 7   // Monday first

	implicitWidth: week.width
	implicitHeight: week.height

	Row {
		id: week
		spacing: Theme.px(22)

		Repeater {
			model: 7

			Column {
				id: day
				required property int index
				readonly property bool today: index === root.todayIndex
				readonly property date date: new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate() - root.todayIndex + index)

				spacing: Theme.px(10)

				Text {
					anchors.horizontalCenter: parent.horizontalCenter
					text: Theme.locale.dayName((day.index + 1) % 7, Locale.NarrowFormat)
					color: Theme.textDim
					font { family: Theme.font; pixelSize: Theme.px(13); weight: Font.Medium; letterSpacing: Theme.px(1) }
				}

				Rectangle {
					width: Theme.px(36)
					height: width
					radius: width / 2
					color: day.today ? Theme.accent : "transparent"

					Text {
						anchors.centerIn: parent
						text: day.date.getDate()
						color: day.today ? Theme.accentInk : Theme.text
						font { family: Theme.font; pixelSize: Theme.px(16); weight: day.today ? Font.DemiBold : Font.Normal; features: { "tnum": 1 } }
					}
				}
			}
		}
	}
}
