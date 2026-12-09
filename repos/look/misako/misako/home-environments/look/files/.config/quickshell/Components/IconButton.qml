import QtQuick
import ".."

Surface {
    id: root

    property string icon
    property string fam
    property int size: 32
    property int iconSize: 22
    property color iconColor: Theme.vars.colorFont

    signal clicked()

    implicitWidth: size
    implicitHeight: size
    opacity: enabled ? 1 : 0.35

    IconText {
        anchors.centerIn: parent
        fam: root.fam
        text: root.icon
        color: root.iconColor
        font.pixelSize: root.iconSize
    }

    InteractArea {
        enabled: root.enabled
        onLeftClick: root.clicked()
    }
}
