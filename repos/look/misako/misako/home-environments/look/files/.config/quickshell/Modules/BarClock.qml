import QtQuick
import Quickshell
import "../Components"
import "../Services"
import "../Windows"
import ".."

BorderBarModule {
    id: root
    property var _public: SharedVariables.clock = root

    LazyLoader {
        id: clockLoader
        loading: false
        component: ClockWindow { loader: clockLoader }
    }

    StyledText {
        text: Qt.formatDateTime(ClockService.clock.date, "hh:mm ddd, MMM dd")
        anchors.verticalCenter: parent.verticalCenter
    }

    InteractArea {
        onLeftClick: clockLoader.active = !clockLoader.active
    }
}
