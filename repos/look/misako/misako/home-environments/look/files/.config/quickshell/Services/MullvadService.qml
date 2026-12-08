pragma Singleton

import Quickshell.Io
import QtQuick
import Quickshell
import ".."

Scope {
    id: root

    function capitalize(str) {
        if (!str) return null
        return str.charAt(0).toUpperCase() + str.slice(1)
    }
    function set_relay(relay) {
        if (!relay) return
        _run(["relay", "set", "location", relay])
    }
    function connect()        { _run(["connect"]) }
    function disconnect()     { _run(["disconnect"]) }
    function toggle_connection() {
        (is_connected || is_transitioning) ? disconnect() : connect()
    }
    function lockdown()       { _run(["lockdown-mode", "set", "on"]) }
    function unlockdown()     { _run(["lockdown-mode", "set", "off"]) }
    function auto_connect()   { _run(["auto-connect", "set", "on"]) }
    function unauto_connect() { _run(["auto-connect", "set", "off"]) }
    function allow_lan()      { _run(["lan", "set", "allow"]) }
    function block_lan()      { _run(["lan", "set", "block"]) }

    function reload() {
        var queries = [statusProc, statusLockdown, statusAutoConnect, statusLan]
        for (var i = 0; i < queries.length; i++) {
            if (!queries[i].running) queries[i].running = true
        }
    }

    property var jsonStatus: null
    property var relayList: null

    readonly property string state: capitalize(jsonStatus?.state) || "Unknown"
    readonly property bool is_connected: state === "Connected"
    readonly property bool is_transitioning: state === "Connecting" || state === "Disconnecting"
    property bool locked_down
    property bool is_auto_connect
    property bool is_lan_allowed
    readonly property string country: capitalize(jsonStatus?.details?.location?.country) || "Unknown country"
    readonly property string hostname: jsonStatus?.details?.location?.hostname ?? "Unknown hostname"

    function _run(args) {
        actionComponent.createObject(root, {
            label: args.join(" "),
            command: ["mullvad"].concat(args),
            running: true
        })
    }

    function _startSettling() {
        settleTimer.ticks = 0
        settleTimer.restart()
    }

    onJsonStatusChanged: {
        if (is_transitioning && !settleTimer.running) _startSettling()
    }

    Component.onCompleted: {
        reload()
        relayListProc.running = true
    }

    Component {
        id: actionComponent

        Process {
            property string label: ""

            onExited: (exitCode, exitStatus) => {
                if (exitCode !== 0)
                    console.warn("Mullvad: `" + label + "` failed with exit code " + exitCode)
                root._startSettling()
                destroy()
            }
        }
    }

    Process {
        id: relayListProc
        command: ["mullvad", "relay", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.relayList = text
        }
    }
    Process {
        id: statusProc
        command: ["mullvad", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.jsonStatus = JSON.parse(text)
                } catch (e) {
                    root.jsonStatus = null
                }
            }
        }
    }
    Process {
        id: statusLockdown
        command: ["mullvad", "lockdown-mode", "get"]
        stdout: StdioCollector {
            onStreamFinished: root.locked_down = text.includes(": on")
        }
    }
    Process {
        id: statusAutoConnect
        command: ["mullvad", "auto-connect", "get"]
        stdout: StdioCollector {
            onStreamFinished: root.is_auto_connect = text.includes(": on")
        }
    }
    Process {
        id: statusLan
        command: ["mullvad", "lan", "get"]
        stdout: StdioCollector {
            onStreamFinished: root.is_lan_allowed = text.includes(": allow")
        }
    }

    Timer {
        id: settleTimer
        property int ticks: 0
        readonly property int minTicks: 3
        readonly property int maxTicks: 60

        interval: 500
        repeat: true
        onTriggered: {
            ticks++
            root.reload()
            if (ticks >= maxTicks || (ticks >= minTicks && !root.is_transitioning))
                stop()
        }
    }
    Timer {
        id: constantReload
        interval: 60 * 1000
        running: true
        repeat: true
        onTriggered: root.reload()
    }
}
