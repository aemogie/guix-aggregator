import QtQuick
import QtQuick.Layouts
import ".."

Surface {
    id: root

    property string label
    property bool selected: false

    signal chosen()

    Layout.fillWidth: true
    implicitHeight: 30
    baseColor: selected ? Theme.vars.colorFill : "transparent"

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        IconText {
            text: root.selected ? "radio_button_checked" : "radio_button_unchecked"
            font.pixelSize: 18
            color: root.selected ? Theme.vars.colorMain : Theme.vars.colorFont

            Behavior on color {
                ColorAnimation {
                    duration: Theme.vars.hoverDur
                    easing.type: Theme.vars.hoverEasing
                }
            }
        }

        MonoStyledText {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            elide: Text.ElideRight
            font.pixelSize: 13
            text: root.label
            color: root.selected ? Theme.vars.colorMain : Theme.vars.colorFont

            Behavior on color {
                ColorAnimation {
                    duration: Theme.vars.hoverDur
                    easing.type: Theme.vars.hoverEasing
                }
            }
        }
    }

    InteractArea {
        onLeftClick: root.chosen()
    }
}
