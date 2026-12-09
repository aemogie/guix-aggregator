import QtQuick
import ".."

Item {
    id: root

    property real from: 0
    property real to: 1
    property real value: 0
    property bool interactive: true
    property int trackHeight: 4
    property int handleSize: 12
    property color trackColor: Theme.vars.colorHollow
    property color fillColor: Theme.vars.colorFill

    readonly property bool pressed: area.pressed
    readonly property bool hovered: area.containsMouse
    readonly property real shown: pressed ? pending : value
    readonly property real ratio: to > from ? Math.max(0, Math.min(1, (shown - from) / (to - from))) : 0

    property real pending: 0

    signal moved(real value)

    implicitWidth: 120
    implicitHeight: handleSize + 4

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.trackHeight
        radius: height / 2
        color: root.trackColor

        Rectangle {
            width: root.ratio * parent.width
            height: parent.height
            radius: parent.radius
            color: root.fillColor
        }
    }

    Rectangle {
        width: root.handleSize
        height: root.handleSize
        radius: width / 2
        x: root.ratio * (root.width - width)
        anchors.verticalCenter: parent.verticalCenter
        color: root.fillColor
        opacity: root.interactive && (root.hovered || root.pressed) ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.vars.hoverDur
                easing.type: Theme.vars.hoverEasing
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function update(x) {
            const r = Math.max(0, Math.min(1, x / width))
            root.pending = root.from + r * (root.to - root.from)
        }

        onPressed: mouse => update(mouse.x)
        onPositionChanged: mouse => { if (pressed) update(mouse.x) }
        onReleased: root.moved(root.pending)
    }
}
