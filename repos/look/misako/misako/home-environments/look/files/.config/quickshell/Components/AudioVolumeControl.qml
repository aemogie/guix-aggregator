import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: root

    property var node
    property string iconOn: "volume_up"
    property string iconOff: "volume_off"
    property real maximum: 1
    property int iconButtonSize: 28

    readonly property var audio: node ? node.audio : null
    readonly property real volume: audio ? audio.volume : 0
    readonly property bool muted: audio ? audio.muted : false

    spacing: 8
    opacity: audio ? 1 : 0.35

    IconButton {
        enabled: root.audio !== null
        size: root.iconButtonSize
        iconSize: 20
        icon: root.muted ? root.iconOff : root.iconOn
        onClicked: root.audio.muted = !root.audio.muted
    }

    VolumeSlider {
        Layout.fillWidth: true
        enabled: root.audio !== null
        value: root.volume
        maximum: root.maximum
        muted: root.muted
        onMoved: v => { if (root.audio) root.audio.volume = v }
    }

    MonoStyledText {
        Layout.preferredWidth: 42
        horizontalAlignment: Text.AlignRight
        font.pixelSize: 13
        color: root.muted ? Theme.vars.colorFill : Theme.vars.colorFont
        text: Math.round(root.volume * 100) + "%"
    }
}
