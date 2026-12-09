import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import ".."

WrapperSurface {
    id: root

    property var player
    property int playerCount: 1

    signal switchPlayer()

    readonly property bool hasPosition: !!player && player.positionSupported && player.lengthSupported && player.length > 0

    function format(seconds) {
        const s = Math.max(0, Math.floor(seconds || 0))
        const h = Math.floor(s / 3600)
        const m = Math.floor((s % 3600) / 60)
        const r = s % 60
        const rr = (r < 10 ? "0" : "") + r
        if (h > 0) return h + ":" + (m < 10 ? "0" : "") + m + ":" + rr
        return m + ":" + rr
    }

    baseColor: Theme.vars.colorAccent
    margin: 12

    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && !!root.player && root.player.isPlaying && root.player.positionSupported
        onTriggered: root.player.positionChanged()
    }

    ColumnLayout {
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            ClippingRectangle {
                Layout.preferredWidth: 72
                Layout.preferredHeight: 72
                radius: Theme.vars.roundness - 4
                color: Theme.vars.colorHollow

                Image {
                    id: art
                    anchors.fill: parent
                    source: root.player?.trackArtUrl ?? ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: status === Image.Ready
                }
                IconText {
                    anchors.centerIn: parent
                    text: "music_note"
                    font.pixelSize: 32
                    visible: art.status !== Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                MonoStyledText {
                    Layout.fillWidth: true
                    text: root.player?.trackTitle || "Unknown title"
                    elide: Text.ElideRight
                    font.pixelSize: 16
                }
                MonoStyledText {
                    Layout.fillWidth: true
                    text: root.player?.trackArtist || "Unknown artist"
                    elide: Text.ElideRight
                    color: Theme.vars.colorFill
                    font.pixelSize: 12
                }
                MonoStyledText {
                    Layout.fillWidth: true
                    text: root.player?.identity ?? ""
                    elide: Text.ElideRight
                    opacity: 0.6
                    font.pixelSize: 12
                }
            }

            IconButton {
                Layout.alignment: Qt.AlignTop
                visible: root.playerCount > 1
                icon: "swap_horiz"
                size: 28
                iconSize: 20
                onClicked: root.switchPlayer()
            }
        }

        SeekBar {
            Layout.fillWidth: true
            visible: root.hasPosition
            from: 0
            to: root.player?.length ?? 1
            value: root.player?.position ?? 0
            interactive: root.player?.canSeek ?? false
            onMoved: v => {
                root.player.position = v
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.hasPosition

            MonoStyledText {
                text: root.format(root.player?.position)
                color: Theme.vars.colorFill
                font.pixelSize: 12
            }
            Item {
                Layout.fillWidth: true
            }
            MonoStyledText {
                text: root.format(root.player?.length)
                color: Theme.vars.colorFill
                font.pixelSize: 12
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8

            IconButton {
                icon: "skip_previous"
                enabled: root.player?.canGoPrevious ?? false
                onClicked: root.player.previous()
            }
            IconButton {
                icon: root.player?.isPlaying ? "pause" : "play_arrow"
                size: 40
                iconSize: 28
                enabled: root.player?.canTogglePlaying ?? false
                onClicked: root.player.togglePlaying()
            }
            IconButton {
                icon: "skip_next"
                enabled: root.player?.canGoNext ?? false
                onClicked: root.player.next()
            }
        }
    }
}
