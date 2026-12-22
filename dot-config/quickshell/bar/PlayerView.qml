import QtQuick

Column {
    id: media
    required property var player
    spacing: 10
    Label { text: media.player?.identity || "No player"; color: Theme.purple; width: parent.width }
    Label {
        width: parent.width
        text: media.player?.trackTitle || "No track playing"
        font.pixelSize: 18
        font.bold: true
        maximumLineCount: 2
        wrapMode: Text.Wrap
    }
    Label { width: parent.width; text: media.player?.trackArtist || ""; color: Theme.muted }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12
        Chip { icon: "󰒮"; enabled: !!media.player?.canGoPrevious; onClicked: media.player.previous() }
        Chip {
            icon: media.player?.isPlaying ? "󰏤" : "󰐊"
            tint: Theme.purple
            selected: true
            width: 50
            enabled: !!media.player?.canTogglePlaying
            onClicked: media.player.togglePlaying()
        }
        Chip { icon: "󰒭"; enabled: !!media.player?.canGoNext; onClicked: media.player.next() }
    }
}
