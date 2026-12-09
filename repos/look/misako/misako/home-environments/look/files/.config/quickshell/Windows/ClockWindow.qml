import QtQuick
import QtQuick.Layouts
import ".."
import "../Components"
import "../Services"

BarPopup {
    id: root
    target: SharedVariables.clock

    property int contentWidth: 320

    CalendarView {
        Layout.fillWidth: true
        Layout.preferredWidth: root.contentWidth
    }
    MediaView {
        Layout.fillWidth: true
        Layout.preferredWidth: root.contentWidth
        visible: MediaService.hasPlayers
        player: MediaService.active
        playerCount: MediaService.players.length
        onSwitchPlayer: MediaService.cycle()
    }
}
