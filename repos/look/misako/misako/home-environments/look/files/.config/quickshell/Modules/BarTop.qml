import Quickshell
import QtQuick
import Quickshell.Wayland
import ".."
import "../Components"

Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
        id: barTop

        required property var modelData
        screen: modelData

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell-bartop"

        anchors {
            top: true
            left: true
            right: true
        }

        margins {
            left: Theme.vars.barSideMargin
            right: Theme.vars.barSideMargin
        }

        color: "transparent"
        implicitHeight: Theme.vars.barSize

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            BarLauncher {}
            BarCpuUsage {}
            BarCpuTemperature {}
            BarMemoryUsage {}
            BarBattery {}
            BarWorkspaces {}
            // BarWindow {}
        }
        Row {
            anchors.centerIn: parent
            BarClock {}
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            spacing: Theme.vars.barModuleSideMargin - 2
            BarTray {}
            BarMullvad {}
            BarAudioSinkVolume {}
            BarAudioSourceVolume {}
            BarNotification {}
            BarIdle {}
        }
    }
}
