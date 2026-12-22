import QtQuick

Column {
    id: controls
    required property BarState dataSource
    signal launch(string command)
    readonly property var devices: dataSource.adapter?.devices.values.filter(d => d.connected) ?? []
    spacing: 14
    Item {
        width: parent.width
        height: 26
        Label { text: "Control center"; font.pixelSize: 18; font.bold: true }
        Chip {
            anchors.right: parent.right
            icon: controls.dataSource.volumeIcon
            label: controls.dataSource.audio?.muted ? "Unmute" : "Mute"
            enabled: !!controls.dataSource.audio
            background: Theme.surface
            onClicked: controls.dataSource.audio.muted = !controls.dataSource.audio.muted
        }
    }
    Row {
        spacing: 10
        Chip {
            width: (controls.width - 10) / 2
            height: 38
            icon: controls.dataSource.wifiIcon
            label: "Wi-Fi"
            selected: controls.dataSource.wireless
            background: Theme.surface
            onClicked: controls.dataSource.toggleWifi()
        }
        Chip {
            width: (controls.width - 10) / 2
            height: 38
            icon: "󰂯"
            label: "Bluetooth"
            enabled: !!controls.dataSource.adapter
            selected: !!controls.dataSource.adapter?.enabled
            tint: Theme.purple
            background: Theme.surface
            onClicked: controls.dataSource.adapter.enabled = !controls.dataSource.adapter.enabled
        }
    }
    Row {
        spacing: 10
        Chip {
            width: (controls.width - 10) / 2
            maxLabelWidth: width - 44
            icon: ""
            label: controls.dataSource.network?.name || "Networks"
            onClicked: controls.launch("nmtui")
        }
        Chip {
            width: (controls.width - 10) / 2
            maxLabelWidth: width - 44
            icon: ""
            label: controls.devices[0]?.name || "Devices"
            tint: Theme.purple
            onClicked: controls.launch("bluetui")
        }
    }
    Meter {
        width: parent.width
        title: controls.dataSource.audio?.muted ? "Volume · muted" : "Volume"
        detail: controls.dataSource.audio ? controls.dataSource.volume + "%" : "Unavailable"
        tint: Theme.purple
        value: controls.dataSource.volume / 100
        interactive: !!controls.dataSource.audio
        onAdjusted: percent => controls.dataSource.setVolume(percent)
    }
    Meter {
        visible: controls.dataSource.stats.brightness != null
        width: parent.width
        title: "Brightness"
        detail: controls.dataSource.brightness + "%"
        tint: Theme.gold
        value: controls.dataSource.brightness / 100
        interactive: true
        onAdjusted: percent => controls.dataSource.setBrightness(percent)
    }
    Meter {
        visible: !!controls.dataSource.battery?.isPresent
        width: parent.width
        title: controls.dataSource.low ? "Low battery" : controls.dataSource.charging ? "Charging" : "Battery"
        detail: controls.dataSource.charge + "%"
        tint: controls.dataSource.low ? Theme.red : Theme.green
        value: controls.dataSource.charge / 100
    }
}
