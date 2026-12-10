import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."

Scope {
    id: root

    property int revision: 0
    property var pendingSink: null
    property var pendingSource: null
    property var links: []
    property var defaultNames: ({ sink: "", source: "" })
    readonly property var all: Pipewire.nodes.values

    readonly property var sinks: select("sink")
    readonly property var sources: select("source")
    readonly property var playbacks: select("playback")
    readonly property var captures: select("capture")

    readonly property var defaultSink: pendingSink || byName(defaultNames.sink, "sink") || Pipewire.defaultAudioSink
    readonly property var defaultSource: pendingSource || byName(defaultNames.source, "source") || Pipewire.defaultAudioSource

    function kindOf(node) {
        const mc = (node.properties || {})["media.class"] || ""
        if (mc.startsWith("Audio/Sink")) return "sink"
        if (mc.startsWith("Audio/Source")) return "source"
        if (mc === "Stream/Output/Audio") return "playback"
        if (mc === "Stream/Input/Audio") return "capture"
        return ""
    }

    function hiddenByPattern(node, kind) {
        const table = Theme.vars.audioHidden
        const list = table ? table[kind] : null
        if (!list || list.length === 0) return false
        const fields = [nameOf(node), node.name, node.description, node.nickname]
            .filter(f => typeof f === "string" && f !== "")
        return list.some(entry => {
            let re
            try {
                re = new RegExp(String(entry), "i")
            } catch (e) {
                return false
            }
            return fields.some(f => re.test(f))
        })
    }

    function select(kind) {
        root.revision
        return root.all.filter(n => root.kindOf(n) === kind && !root.hiddenByPattern(n, kind))
    }

    function prop(node, key) {
        return (node.properties || {})[key] || ""
    }

    function nameOf(node) {
        return prop(node, "application.name") || node.nickname || node.description || node.name
    }

    function detailOf(node) {
        return prop(node, "media.name")
    }

    function iconOf(node) {
        return prop(node, "application.icon-name") || prop(node, "media.icon-name") || prop(node, "application.process.binary")
    }

    function iconCandidates(node) {
        return [
            prop(node, "application.icon-name"),
            prop(node, "media.icon-name"),
            prop(node, "application.process.binary"),
            prop(node, "application.name"),
            node.name
        ].filter(c => c !== "")
    }

    function byName(name, kind) {
        if (!name) return null
        root.revision
        return root.all.find(n => n.name === name && root.kindOf(n) === kind) || null
    }

    function isNative(node, kind) {
        return prop(node, "media.class") === (kind === "sink" ? "Audio/Sink" : "Audio/Source")
    }

    function same(a, b) {
        return !!a && !!b && a.id === b.id
    }

    function isDefault(node) {
        return same(node, defaultSink) || same(node, defaultSource)
    }

    function setDefault(node) {
        const kind = kindOf(node)
        if (kind !== "sink" && kind !== "source") return
        if (kind === "sink") pendingSink = node
        else pendingSource = node
        if (isNative(node, kind)) {
            if (kind === "sink") Pipewire.preferredDefaultAudioSink = node
            else Pipewire.preferredDefaultAudioSource = node
        } else {
            const value = JSON.stringify({ name: node.name })
            run(["pw-metadata", "-n", "default", "0", "default.configured.audio." + kind, value, "Spa:String:JSON"])
        }
        settle.restart()
        after.restart()
    }

    function peerOf(node) {
        if (!node) return null
        const id = node.id
        const link = root.links.find(l => l.output === id || l.input === id)
        if (!link) return null
        const otherId = link.output === id ? link.input : link.output
        return root.all.find(n => n.id === otherId) || null
    }

    function parseLinks(text) {
        let data
        try {
            data = JSON.parse(text)
        } catch (e) {
            return
        }
        const found = []
        const names = { sink: "", source: "" }
        for (const o of data) {
            if (o.type === "PipeWire:Interface:Metadata") {
                if (((o.props || {})["metadata.name"]) !== "default") continue
                for (const m of (o.metadata || [])) {
                    let v = m.value
                    if (typeof v === "string") {
                        try { v = JSON.parse(v) } catch (e) { continue }
                    }
                    if (!v || typeof v.name !== "string") continue
                    if (m.key === "default.audio.sink") names.sink = v.name
                    else if (m.key === "default.audio.source") names.source = v.name
                }
                continue
            }
            if (o.type !== "PipeWire:Interface:Link") continue
            const info = o.info || {}
            const props = info.props || {}
            if (info.state === "error") continue
            const output = props["link.output.node"] ?? info["output-node-id"]
            const input = props["link.input.node"] ?? info["input-node-id"]
            if (output === undefined || input === undefined) continue
            found.push({ output: output, input: input })
        }
        root.links = found
        root.defaultNames = names
        if (names.sink && root.pendingSink && root.pendingSink.name === names.sink) root.pendingSink = null
        if (names.source && root.pendingSource && root.pendingSource.name === names.source) root.pendingSource = null
    }

    function refreshLinks() {
        if (!dump.running) dump.running = true
    }

    function route(stream, device) {
        const serial = prop(device, "object.serial")
        if (serial === "") return
        run(["pw-metadata", String(stream.id), "target.object", String(serial), "Spa:Id"])
        after.restart()
    }

    function run(command) {
        runner.createObject(root, { command: command, running: true })
    }

    PwObjectTracker {
        objects: root.all
    }

    Process {
        id: dump
        command: ["pw-dump"]
        stdout: StdioCollector {
            onStreamFinished: root.parseLinks(text)
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshLinks()
    }

    Timer {
        id: after
        interval: 400
        onTriggered: root.refreshLinks()
    }

    Timer {
        id: settle
        interval: 1500
        onTriggered: {
            root.pendingSink = null
            root.pendingSource = null
        }
    }

    Connections {
        target: Pipewire

        function onDefaultAudioSinkChanged() {
            root.pendingSink = null
        }

        function onDefaultAudioSourceChanged() {
            root.pendingSource = null
        }
    }

    Instantiator {
        model: root.all
        delegate: Connections {
            required property var modelData
            target: modelData
            function onReadyChanged() {
                root.revision++
            }
        }
    }

    Component {
        id: runner
        Process {
            onExited: destroy()
        }
    }
}
