import QtQuick

Column {
    id: view
    required property BarState dataSource
    readonly property var notices: dataSource.notifications
    spacing: 12
    Item {
        width: parent.width
        height: 26
        Label { text: "Notifications"; font.pixelSize: 16; font.bold: true }
        Chip {
            anchors.right: parent.right
            label: "Clear history"
            enabled: view.notices.history.length > 0
            background: Theme.surface
            onClicked: view.dataSource.send("clear")
        }
    }
    Chip {
        width: parent.width
        height: 34
        enabled: view.notices.paused !== null
        icon: selected ? "󰂛" : "󰂚"
        label: "Do Not Disturb · " + (selected ? "On" : "Off")
        tint: Theme.purple
        selected: !!view.notices.paused
        background: Theme.surface
        onClicked: view.dataSource.send("pause")
    }
    Label {
        visible: !view.notices.history.length
        text: view.notices.paused === null ? "Dunst unavailable" : "No notification history"
        color: Theme.muted
        anchors.horizontalCenter: parent.horizontalCenter
        height: 54
    }
    ListView {
        width: parent.width
        height: Math.min(contentHeight, 330)
        visible: count > 0
        spacing: 6
        clip: true
        model: view.notices.history
        delegate: Rectangle {
            id: notice
            required property var modelData
            width: ListView.view.width
            height: message.height + 22
            radius: 9
            color: Theme.surface
            Column {
                id: message
                x: 12
                y: 11
                width: parent.width - 50
                spacing: 5
                Label { text: notice.modelData.appname; width: parent.width; color: Theme.blue; font.pixelSize: 12 }
                Label { text: notice.modelData.summary; width: parent.width; font.bold: true }
                Label {
                    text: notice.modelData.body
                    visible: text !== ""
                    width: parent.width
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    color: Theme.muted
                }
            }
            Chip {
                anchors.right: parent.right
                icon: ""
                tint: Theme.muted
                onClicked: view.dataSource.send("remove " + notice.modelData.id)
            }
        }
    }
}
