pragma Singleton
import Quickshell
import Quickshell.Services.Mpris

Scope {
    id: root

    property string selected: ""

    readonly property var players: Mpris.players.values
    readonly property bool hasPlayers: players.length > 0

    readonly property var active: {
        const list = players
        for (let i = 0; i < list.length; i++) {
            if (list[i].dbusName === selected) return list[i]
        }
        for (let i = 0; i < list.length; i++) {
            if (list[i].isPlaying) return list[i]
        }
        return list.length > 0 ? list[0] : null
    }

    function cycle() {
        const list = players
        if (list.length < 2) return
        let index = 0
        for (let i = 0; i < list.length; i++) {
            if (list[i] === active) index = i
        }
        selected = list[(index + 1) % list.length].dbusName
    }
}
