import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell
import Quickshell.Services.SystemTray
import "../Components"

BorderBarModule {
    id: root
    visible: repeater.count > 0

    Row {
        spacing: 0
        Repeater {
            id: repeater
            model: SystemTray.items
            Surface {
                id: slot
                required property SystemTrayItem modelData

                property var trayMenu: modelData.menu

                radius: 8
                implicitWidth: icon.implicitWidth + 6
                implicitHeight: icon.implicitHeight + 6

                IconImage {
                    id: icon
                    anchors.centerIn: parent
                    source: slot.modelData.icon
                    implicitSize: 18
                }

                QsMenuAnchor {
                    id: anchorMenu
                    menu: slot.trayMenu
                    anchor {
                        item: slot
                        edges: Edges.Bottom
                    }
                }
                InteractArea {
                    onLeftClick: {
                        slot.modelData.activate()
                    }
                    onRightClick: {
                        anchorMenu.open()
                    }
                }
            }
        }
    }
}
