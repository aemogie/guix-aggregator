import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import ".."

PanelWindow {
    id: root

    default property alias contents: innerLayout.data
    property var loader
    property var target

    property int flare: Theme.vars.roundness
    property int bodyRadius: Theme.vars.roundness
    property int bodyMargin: 14
    property int spacing: 10
    property int shadowPad: Theme.vars.shadowBlurMax + 4
    property int openDuration: Theme.vars.popupOpenDur
    property int closeDuration: Theme.vars.popupCloseDur
    property real barOffsetX: Theme.vars.barSideMargin

    property real progress: 0
    property bool closing: false

    property real centerX: sceneCenter()

    readonly property real bodyW: content.implicitWidth
    readonly property real bodyH: content.implicitHeight
    readonly property real fullW: bodyW + 2 * flare
    readonly property real animH: bodyH * progress

    readonly property real edgeInset: Theme.vars.sideSize + Theme.vars.roundness
    readonly property real shapeLeft: Math.round(Math.max(edgeInset, Math.min(screen.width - edgeInset - fullW, centerX - fullW / 2)))

    readonly property real winLeft: Math.max(0, shapeLeft - shadowPad)
    readonly property real winRight: Math.min(screen.width, shapeLeft + fullW + shadowPad)
    readonly property real shapeX: shapeLeft - winLeft

    function sceneCenter() {
        if (!root.target) return root.screen.width / 2
        const p = root.target.mapToItem(null, root.target.width / 2, 0)
        return p.x + root.barOffsetX
    }

    function close() {
        if (root.closing) return
        root.closing = true
        grab.active = false
        openAnim.stop()
        closeAnim.start()
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-barpopup"

    anchors {
        top: true
        left: true
    }
    margins.left: winLeft
    margins.top: Theme.vars.barSize

    implicitWidth: Math.ceil(winRight - winLeft)
    implicitHeight: Math.max(1, Math.ceil(screen.height - Theme.vars.barSize))

    mask: Region { item: hitbox }

    Component.onCompleted: openAnim.start()

    NumberAnimation {
        id: openAnim
        target: root
        property: "progress"
        to: 1
        duration: root.openDuration
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: closeAnim
        target: root
        property: "progress"
        to: 0
        duration: root.closeDuration
        easing.type: Easing.InCubic
        onFinished: if (root.loader) root.loader.active = false
    }

    Timer {
        interval: 200
        repeat: true
        running: !root.closing
        onTriggered: root.centerX = root.sceneCenter()
    }

    HyprlandFocusGrab {
        id: grab
        windows: [ root ]
        active: true
        onCleared: root.close()
    }

    Item {
        focus: true
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Escape) {
                event.accepted = true
                root.close()
            }
        }
    }

    Item {
        id: stage
        anchors.fill: parent

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "#ff000000"
            shadowVerticalOffset: 0
            shadowHorizontalOffset: 0
            blurMax: Theme.vars.shadowBlurMax
            shadowBlur: Theme.vars.shadowBlur
        }

        Shape {
            id: shape
            x: root.shapeX
            y: 0
            width: root.fullW
            height: root.animH
            visible: root.animH > 1
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                id: outline

                readonly property real f: Math.max(0.5, Math.min(root.flare, root.animH / 2))
                readonly property real r: Math.max(0.5, Math.min(root.bodyRadius, root.animH - f))
                readonly property real fl: root.flare
                readonly property real w: root.bodyW
                readonly property real h: root.animH

                fillColor: Theme.vars.colorMain
                strokeColor: "transparent"
                strokeWidth: -1

                startX: fl - f
                startY: 0
                PathArc { x: outline.fl; y: outline.f; radiusX: outline.f; radiusY: outline.f; direction: PathArc.Clockwise }
                PathLine { x: outline.fl; y: outline.h - outline.r }
                PathArc { x: outline.fl + outline.r; y: outline.h; radiusX: outline.r; radiusY: outline.r; direction: PathArc.Counterclockwise }
                PathLine { x: outline.fl + outline.w - outline.r; y: outline.h }
                PathArc { x: outline.fl + outline.w; y: outline.h - outline.r; radiusX: outline.r; radiusY: outline.r; direction: PathArc.Counterclockwise }
                PathLine { x: outline.fl + outline.w; y: outline.f }
                PathArc { x: outline.fl + outline.w + outline.f; y: 0; radiusX: outline.f; radiusY: outline.f; direction: PathArc.Clockwise }
                PathLine { x: outline.fl - outline.f; y: 0 }
            }
        }
    }

    Item {
        id: reveal
        x: root.shapeX + root.flare
        y: 0
        width: root.bodyW
        height: root.animH
        clip: true
        opacity: Math.max(0, Math.min(1, (root.progress - 0.2) / 0.6))

        WrapperRectangle {
            id: content
            color: "transparent"
            margin: root.bodyMargin

            ColumnLayout {
                id: innerLayout
                spacing: root.spacing
            }
        }
    }

    Item {
        id: hitbox
        x: root.shapeX + root.flare
        y: 0
        width: root.bodyW
        height: root.animH
    }
}
