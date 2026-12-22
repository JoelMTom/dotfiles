import QtQuick

Column {
    id: calendar
    required property date today
    property int offset: 0
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    spacing: 10
    Item {
        width: parent.width
        height: 28
        Label {
            text: Qt.formatDate(calendar.month, "MMMM yyyy")
            font.pixelSize: 18
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            anchors.right: parent.right
            Chip { icon: ""; onClicked: calendar.offset-- }
            Chip { label: "Today"; background: Theme.surface; onClicked: calendar.offset = 0 }
            Chip { icon: ""; onClicked: calendar.offset++ }
        }
    }
    Grid {
        columns: 7
        rowSpacing: 4
        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label {
                required property string modelData
                text: modelData
                color: Theme.cyan
                width: calendar.width / 7
                height: 28
                horizontalAlignment: Text.AlignHCenter
            }
        }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property date day: new Date(calendar.month.getFullYear(), calendar.month.getMonth(),
                                                     index + 1 - (calendar.month.getDay() + 6) % 7)
                readonly property bool current: day.getMonth() === calendar.month.getMonth()
                readonly property bool today: current && calendar.offset === 0 && day.getDate() === calendar.today.getDate()
                width: calendar.width / 7
                height: 31
                Rectangle {
                    visible: parent.today
                    anchors.centerIn: parent
                    width: 34
                    height: 30
                    radius: 9
                    color: Theme.blue
                }
                Label {
                    anchors.centerIn: parent
                    text: parent.day.getDate()
                    color: parent.today ? Theme.base : parent.current ? Theme.text : Theme.muted
                    opacity: parent.current ? 1 : 0.5
                }
            }
        }
    }
}
