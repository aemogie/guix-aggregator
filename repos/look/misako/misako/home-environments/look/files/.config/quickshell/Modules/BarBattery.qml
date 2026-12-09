import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import "../Components"

CleanBarModule {
    id: root

    property string supplyPath: "/sys/class/power_supply/BAT0"
    property int pollInterval: 5000

    readonly property bool hasBattery: probe.loaded
    readonly property int _capacity: hasBattery ? Math.max(0, Math.min(100, parseInt(capacity.text()) || 0)) : 0
    readonly property string _status: hasBattery ? status.text().trim() : ""
    readonly property bool _charging: _status === "Charging" || _status === "Full"

    visible: hasBattery
    width: visible ? implicitWidth : 0

    icon: _charging ? "󰂄" : _batteryIcon()
    fam: "nf"
    usage: _capacity / 100.0
    icon_extra_spacing: 3

    function _batteryIcon() {
        if (_capacity > 90) return "󰁹"
        if (_capacity > 80) return "󰂂"
        if (_capacity > 70) return "󰂁"
        if (_capacity > 60) return "󰂀"
        if (_capacity > 50) return "󰁿"
        if (_capacity > 40) return "󰁾"
        if (_capacity > 30) return "󰁽"
        if (_capacity > 20) return "󰁼"
        if (_capacity > 10) return "󰁻"
        return "󰁺"
    }

    FileView {
        id: probe
        path: root.supplyPath + "/capacity"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: capacity
        path: root.hasBattery ? root.supplyPath + "/capacity" : ""
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: status
        path: root.hasBattery ? root.supplyPath + "/status" : ""
        blockLoading: true
        printErrors: false
    }

    Timer {
        interval: root.pollInterval
        repeat: true
        running: root.hasBattery
        onTriggered: {
            capacity.reload()
            status.reload()
        }
    }

    InteractArea {
        onLeftClick: Hyprland.dispatch(`hl.dsp.exec_cmd('exec hyprctl notify 1 5000 0 Battery: ${root._capacity}%')`)
        onRightClick: Hyprland.dispatch(`hl.dsp.exec_cmd('exec hyprctl notify 1 5000 0 Status: ${root._charging ? "Charging" : "Discharging"}')`)
    }
}
