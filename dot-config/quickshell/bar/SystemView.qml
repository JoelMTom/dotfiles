import QtQuick

Column {
    id: monitor
    required property BarState dataSource
    readonly property var stats: dataSource.stats
    spacing: 14
    Item {
        width: parent.width
        height: 24
        Label { text: "System"; font.pixelSize: 16; font.bold: true }
        Label {
            anchors.right: parent.right
            text: "Up " + Math.floor(monitor.stats.uptime / 60) + "h " + monitor.stats.uptime % 60 + "m"
            color: Theme.muted
        }
    }
    Meter {
        width: parent.width
        title: "CPU"
        detail: monitor.stats.cpu + "%"
        tint: Theme.blue
        value: monitor.stats.cpu / 100
    }
    Meter {
        width: parent.width
        title: "Memory"
        detail: monitor.stats.memory.toFixed(1) + " / " + monitor.stats.total.toFixed(1) + " GiB"
        tint: Theme.purple
        value: monitor.stats.memory / monitor.stats.total
    }
    Meter {
        width: parent.width
        title: "Home"
        detail: Math.round(monitor.stats.free) + " GiB free"
        tint: Theme.cyan
        value: monitor.stats.disk
    }
    Item {
        width: parent.width
        height: 26
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: monitor.dataSource.checking ? "Checking for updates…" : monitor.dataSource.updateFailed
                ? "Update check failed" : monitor.dataSource.updates.length
                ? monitor.dataSource.updates.length + " updates available" : "Up to date"
            color: monitor.dataSource.updateFailed ? Theme.red : Theme.green
        }
        Chip {
            anchors.right: parent.right
            icon: ""
            label: "Refresh"
            background: Theme.surface
            enabled: !monitor.dataSource.checking
            onClicked: monitor.dataSource.refreshUpdates()
        }
    }
    ListView {
        width: parent.width
        height: Math.min(contentHeight, 165)
        visible: count > 0
        clip: true
        model: monitor.dataSource.updates
        delegate: Label {
            required property string modelData
            width: ListView.view.width
            height: 25
            font.pixelSize: 12
            text: modelData
        }
    }
}
