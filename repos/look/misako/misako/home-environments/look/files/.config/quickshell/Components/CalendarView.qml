import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

ColumnLayout {
    id: root

    property int month: new Date().getMonth()
    property int year: new Date().getFullYear()
    property var locale: Qt.locale()
    property int cellSize: 32

    function shift(delta) {
        const d = new Date(year, month + delta, 1)
        year = d.getFullYear()
        month = d.getMonth()
    }

    function reset() {
        const d = new Date()
        year = d.getFullYear()
        month = d.getMonth()
    }

    spacing: 6

    WheelHandler {
        property real accumulated: 0
        onWheel: event => {
            accumulated += event.angleDelta.y
            if (Math.abs(accumulated) >= 120) {
                root.shift(accumulated > 0 ? -1 : 1)
                accumulated = 0
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 4

        IconButton {
            icon: "chevron_left"
            onClicked: root.shift(-1)
        }
        Surface {
            Layout.fillWidth: true
            implicitHeight: root.cellSize

            MonoStyledText {
                anchors.centerIn: parent
                text: root.locale.monthName(root.month) + " " + root.year
                font.pixelSize: 16
            }
            InteractArea {
                onLeftClick: root.reset()
            }
        }
        IconButton {
            icon: "chevron_right"
            onClicked: root.shift(1)
        }
    }

    DayOfWeekRow {
        Layout.fillWidth: true
        locale: root.locale
        spacing: grid.spacing

        delegate: MonoStyledText {
            required property string shortName
            text: shortName.slice(0, 2)
            horizontalAlignment: Text.AlignHCenter
            color: Theme.vars.colorFill
            font.pixelSize: 12
        }
    }

    MonthGrid {
        id: grid
        Layout.fillWidth: true
        month: root.month
        year: root.year
        locale: root.locale
        spacing: 2

        delegate: Item {
            id: cell
            required property var model

            readonly property bool inMonth: model.month === grid.month

            implicitWidth: root.cellSize
            implicitHeight: root.cellSize

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height)
                height: width
                radius: width / 2
                visible: cell.model.today
                color: Theme.vars.colorFill
            }

            MonoStyledText {
                anchors.centerIn: parent
                text: cell.model.day
                font.pixelSize: 13
                color: cell.model.today ? Theme.vars.colorMain : Theme.vars.colorFont
                opacity: cell.inMonth ? 1 : 0.3
            }
        }
    }
}
