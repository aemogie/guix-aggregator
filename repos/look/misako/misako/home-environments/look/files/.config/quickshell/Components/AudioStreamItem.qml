import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import ".."

Rectangle {
    id: root

    property var node
    property var catalog
    property var devices: []
    property string iconOn: "volume_up"
    property string iconOff: "volume_off"
    property real maximum: 1
    property bool expanded: false
    property var pendingPeer: null
    property var scroller: null

    readonly property var peer: catalog.peerOf(node)
    readonly property var fallback: catalog.kindOf(node) === "playback" ? catalog.defaultSink : catalog.defaultSource
    readonly property var shownPeer: pendingPeer || peer || fallback
    readonly property string iconSource: {
        AppSearch.iconsReady
        return AppSearch.findIcon(catalog.iconCandidates(node))
    }

    onExpandedChanged: {
        if (!scroller) return
        if (expanded) scroller.track(optionsBox)
        else scroller.untrack(optionsBox)
    }

    Component.onDestruction: {
        if (scroller) scroller.untrack(optionsBox)
    }

    onPeerChanged: { if (peer) pendingPeer = null }

    Timer {
        id: settle
        interval: 4000
        onTriggered: { if (root.peer) root.pendingPeer = null }
    }

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 20
    radius: Theme.vars.roundness
    color: "transparent"
    border.width: 1
    border.color: Theme.interact(Theme.vars.colorHollow, hover.hovered, false)

    Behavior on border.color {
        ColorAnimation {
            duration: Theme.vars.hoverDur
            easing.type: Theme.vars.hoverEasing
        }
    }

    HoverHandler {
        id: hover
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            IconImage {
                implicitSize: 28
                source: root.iconSource || Quickshell.iconPath("audio-x-generic", true)
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: 0

                MonoStyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.pixelSize: 14
                    text: root.catalog.nameOf(root.node)
                }
                MonoStyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    color: Theme.vars.colorFill
                    text: root.catalog.detailOf(root.node)
                }
            }
        }

        AudioVolumeControl {
            Layout.fillWidth: true
            node: root.node
            iconOn: root.iconOn
            iconOff: root.iconOff
            maximum: root.maximum
        }

        Surface {
            Layout.fillWidth: true
            implicitHeight: 28
            baseColor: Theme.vars.colorHollow

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 6
                spacing: 6

                IconText {
                    text: "alt_route"
                    font.pixelSize: 16
                }
                MonoStyledText {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    text: root.shownPeer ? root.catalog.nameOf(root.shownPeer) : ""
                }
                IconText {
                    text: "expand_more"
                    font.pixelSize: 18
                    rotation: root.expanded ? 180 : 0

                    Behavior on rotation {
                        NumberAnimation {
                            duration: Theme.vars.expandDur
                            easing.type: Theme.vars.expandEasing
                        }
                    }
                }
            }

            InteractArea {
                onLeftClick: root.expanded = !root.expanded
            }
        }

        Item {
            id: optionsBox
            Layout.fillWidth: true
            implicitHeight: root.expanded ? options.implicitHeight : 0
            visible: implicitHeight > 0
            clip: true

            Behavior on implicitHeight {
                NumberAnimation {
                    duration: Theme.vars.expandDur
                    easing.type: Theme.vars.expandEasing
                }
            }

            ColumnLayout {
                id: options
                width: parent.width
                spacing: 4

                Repeater {
                    model: root.devices

                    delegate: AudioDeviceOption {
                        required property var modelData
                        label: root.catalog.nameOf(modelData)
                        selected: root.catalog.same(modelData, root.shownPeer)
                        onChosen: {
                            root.pendingPeer = modelData
                            settle.restart()
                            root.catalog.route(root.node, modelData)
                            root.expanded = false
                        }
                    }
                }
            }
        }
    }
}
