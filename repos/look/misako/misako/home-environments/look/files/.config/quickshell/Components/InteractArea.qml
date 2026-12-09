import QtQuick

MouseArea {
    id: root

    property Item surface

    signal leftClick()
    signal rightClick()

    function findSurface() {
        let p = parent
        while (p) {
            if (p.interactiveSurface === true) return p
            p = p.parent
        }
        return null
    }

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    onClicked: function (mouse) {
        if (mouse.button === Qt.LeftButton) root.leftClick()
        else if (mouse.button === Qt.RightButton) root.rightClick()
    }

    onContainsMouseChanged: if (surface) surface.hovered = containsMouse
    onPressedChanged: if (surface) surface.pressed = pressed

    Component.onCompleted: {
        if (!surface) surface = findSurface()
        if (surface && parent !== surface) parent = surface
    }

    Component.onDestruction: {
        if (surface) {
            surface.hovered = false
            surface.pressed = false
        }
    }
}
