pragma Singleton
import QtQuick
import Quickshell

/* idk1 */
Scope {
    property alias vars: limao

    function interact(base, hovered, pressed) {
        const amount = pressed ? vars.pressAmount : hovered ? vars.hoverAmount : 0
        const tint = vars.colorInteract
        const a = amount + base.a * (1 - amount)
        if (a <= 0) return base
        const keep = base.a * (1 - amount)
        return Qt.rgba(
            (tint.r * amount + base.r * keep) / a,
            (tint.g * amount + base.g * keep) / a,
            (tint.b * amount + base.b * keep) / a,
            a
        )
    }

    QtObject {
        id: limao
        readonly property int sideSize: 6
        readonly property int barSize: 36
        readonly property int barModuleSize: 28
        readonly property int barModuleSideMargin: 7
        readonly property int roundness: 14
        readonly property int hyprlandGapsOut: 10

        readonly property int barSideMargin: sideSize * 2

        readonly property int shadowBlurMax: 20
        readonly property real shadowBlur: 1.3

        readonly property string fontFamily: "Inter Variable"
        readonly property int fontSize: 14

        readonly property color colorMain: "#f0fbf7f0"
        readonly property color colorAccent: "#e0d4ce"
        readonly property color colorHollow: "#d6c5c4"
        readonly property color colorFill: "#ad6030"
        readonly property color colorFont: "#000000"
        readonly property color colorDeselected: "#000000"
        readonly property color colorSelected: Qt.lighter(colorAccent, 1.5)
        readonly property color colorInteract: colorFont

        readonly property real hoverAmount: 0.08
        readonly property real pressAmount: 0.16
        readonly property int hoverDur: 140
        readonly property var hoverEasing: Easing.OutCubic

        readonly property var audioHidden: ({
            sink: ["^fluxer-direct-capture.*$"],
            source: [],
            playback: ["^ncpamixer$"],
            capture: ["^ncpamixer$"]
        })
        readonly property bool volumeScrollEnabled: false

        readonly property int popupOpenDur: 260
        readonly property int popupCloseDur: 180
        readonly property int expandDur: 180
        readonly property var expandEasing: Easing.OutCubic

        readonly property int shadowMarg: 6
        readonly property int notificationDur: 700
        readonly property int notificationMakeSpaceDur: 520
        readonly property int notificationAndEmailHeight: 56
        readonly property int notificationHighlightDur: 900
        readonly property int notificationMarg: 12
        readonly property int contentSpacing: 10
        readonly property int notificationIconSize: 28
        readonly property var notificationEasing: Easing.OutCubic
        readonly property var notificationMakeSpaceEasing: Easing.OutQuart

    }
}

/* Modus */
// QtObject {
//     readonly property color colorMain: "#f0fbf7f0"
//     readonly property color colorAccent: "#f0c9b9b0"
//     readonly property color colorFont: Qt.darker(colorAccent, 3.0)
//     readonly property color colorDeselected: Qt.darker(colorAccent, 3.0)
//     readonly property color colorSelected: Qt.lighter(colorAccent, 1.5)
// }
