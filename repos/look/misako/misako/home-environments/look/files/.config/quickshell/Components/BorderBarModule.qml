import QtQuick
import ".."

BarModule {
    property color borderBase: Theme.vars.colorHollow

    border.width: 1
    border.color: Theme.interact(borderBase, hovered, pressed)

    Behavior on border.color {
        ColorAnimation {
            duration: Theme.vars.hoverDur
            easing.type: Theme.vars.hoverEasing
        }
    }

    // This fixes border calc
    // leftMargin: Theme.vars.barModuleSideMargin - border.width
    // rightMargin: Theme.vars.barModuleSideMargin - border.width
}
