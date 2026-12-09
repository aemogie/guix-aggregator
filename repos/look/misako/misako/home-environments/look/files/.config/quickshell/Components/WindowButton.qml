import QtQuick
import QtQuick.Layouts
import Quickshell
import "."
import ".."

Surface {
    id: root

    property string text: ""

    baseColor: Theme.vars.colorFill
    Layout.fillWidth: true
    implicitHeight: 30

    MonoStyledText {
        text: root.text
        anchors.centerIn: parent
    }
}
