import QtQuick
import QtQuick.Layouts
import ".."

ColumnLayout {
    id: root

    property bool output: true
    property real maximum: 1
    property int maxListHeight: 320

    readonly property var devices: output ? audioNodes.sinks : audioNodes.sources
    readonly property var streams: output ? audioNodes.playbacks : audioNodes.captures
    readonly property var master: output ? audioNodes.defaultSink : audioNodes.defaultSource
    readonly property string iconOn: output ? "volume_up" : "mic"
    readonly property string iconOff: output ? "volume_off" : "mic_off"

    spacing: 10

    AudioNodes {
        id: audioNodes
    }

    CategoryText {
        text: root.output ? "Output" : "Input"
    }

    AudioVolumeControl {
        Layout.fillWidth: true
        node: root.master
        iconOn: root.iconOn
        iconOff: root.iconOff
        maximum: root.maximum
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 4

        Repeater {
            model: root.devices

            delegate: AudioDeviceOption {
                required property var modelData
                label: audioNodes.nameOf(modelData)
                selected: audioNodes.same(modelData, root.master)
                onChosen: audioNodes.setDefault(modelData)
            }
        }
    }

    CategoryText {
        text: "Applications"
    }

    MonoStyledText {
        visible: root.streams.length === 0
        Layout.fillWidth: true
        font.pixelSize: 12
        color: Theme.vars.colorFill
        text: root.output ? "Nothing is playing audio." : "Nothing is recording audio."
    }

    AutoScrollFlickable {
        id: flick
        visible: root.streams.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(list.implicitHeight, root.maxListHeight)
        contentWidth: width
        contentHeight: list.implicitHeight

        ColumnLayout {
            id: list
            width: flick.width
            spacing: 8

            Repeater {
                model: root.streams

                delegate: AudioStreamItem {
                    required property var modelData
                    node: modelData
                    scroller: flick
                    catalog: audioNodes
                    devices: root.devices
                    iconOn: root.iconOn
                    iconOff: root.iconOff
                    maximum: root.maximum
                }
            }
        }
    }
}
