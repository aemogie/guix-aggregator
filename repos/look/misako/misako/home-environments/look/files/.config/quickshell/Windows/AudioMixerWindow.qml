import QtQuick
import QtQuick.Layouts
import "../Components"
import ".."

BarPopup {
    id: root

    property bool output: true
    property int contentWidth: 360

    target: output ? SharedVariables.sink : SharedVariables.source

    AudioMixerView {
        Layout.fillWidth: true
        Layout.preferredWidth: root.contentWidth
        output: root.output
    }
}
