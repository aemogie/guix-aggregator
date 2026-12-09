import QtQuick
import ".."

Item {
    id: root

    property real value: 0
    property real maximum: 1
    property real step: 0.05
    property int trackHeight: 5
    property int trackHeightActive: 8
    property int handleSize: 14
    property color trackColor: Theme.vars.colorHollow
    property color fillColor: Theme.vars.colorFill
    property bool muted: false

    readonly property bool hovered: area.containsMouse
    readonly property bool pressed: area.pressed
    readonly property bool active: hovered || pressed
    readonly property real shown: pressed ? dragValue : value
    readonly property real ratio: maximum > 0 ? Math.max(0, Math.min(1, shown / maximum)) : 0

    property real dragValue: 0

    signal moved(real value)

    function clamp(v) {
        return Math.round(Math.max(0, Math.min(maximum, v)) * 100) / 100
    }

    implicitWidth: 140
    implicitHeight: 24

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.active ? root.trackHeightActive : root.trackHeight
        radius: height / 2
        color: root.trackColor

        Behavior on height {
            NumberAnimation {
                duration: Theme.vars.hoverDur
                easing.type: Theme.vars.hoverEasing
            }
        }

        Rectangle {
            width: root.ratio * parent.width
            height: parent.height
            radius: parent.radius
            color: Theme.interact(root.fillColor, root.hovered, root.pressed)
            opacity: root.muted ? 0.4 : 1

            Behavior on width {
                enabled: !root.pressed
                NumberAnimation {
                    duration: Theme.vars.hoverDur
                    easing.type: Theme.vars.hoverEasing
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.vars.hoverDur
                    easing.type: Theme.vars.hoverEasing
                }
            }
        }

        Rectangle {
            visible: root.maximum > 1
            x: parent.width / root.maximum - width / 2
            width: 2
            height: parent.height + 6
            anchors.verticalCenter: parent.verticalCenter
            radius: 1
            color: Theme.vars.colorFont
            opacity: 0.35
        }
    }

    Rectangle {
        width: root.handleSize
        height: root.handleSize
        radius: width / 2
        x: root.ratio * (root.width - width)
        anchors.verticalCenter: parent.verticalCenter
        color: root.fillColor
        opacity: root.active ? 1 : 0
        scale: root.pressed ? 1.15 : root.active ? 1 : 0.6

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.vars.hoverDur
                easing.type: Theme.vars.hoverEasing
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.vars.hoverDur
                easing.type: Theme.vars.hoverEasing
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function update(x) {
            root.dragValue = root.clamp(x / width * root.maximum)
            root.moved(root.dragValue)
        }

        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x) }
        onWheel: wheel => {
            if (!Theme.vars.volumeScrollEnabled) {
                wheel.accepted = false
                return
            }
            const dir = wheel.angleDelta.y > 0 ? 1 : -1
            root.moved(root.clamp(root.value + dir * root.step))
            wheel.accepted = true
        }
    }
}
