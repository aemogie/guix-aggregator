import QtQuick
import Quickshell.Widgets
import ".."

WrapperRectangle {
    id: root

    property color baseColor: "transparent"
    property bool hovered: false
    property bool pressed: false
    readonly property bool interactiveSurface: true

    radius: Theme.vars.roundness
    color: Theme.interact(baseColor, hovered, pressed)

    Behavior on color {
        ColorAnimation {
            duration: Theme.vars.hoverDur
            easing.type: Theme.vars.hoverEasing
        }
    }
}
