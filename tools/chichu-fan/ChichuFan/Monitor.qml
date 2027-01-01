import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services

Scope {
    id: root
    property string pluginId: ""
    property var pluginService: null
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/chichu-fan"
    property var dataNow: ({})
    property string failure: ""
    readonly property bool busy: action.running
    readonly property bool awake: !SessionService.locked && !IdleService.isShellLocked

    function run(command) {
        if (action.running) return
        failure = ""
        action.command = [tool, command, "--json"]
        action.running = true
    }
    function receive(line, explicit) {
        try {
            const update = JSON.parse(line)
            if (!explicit && action.running) return
            if (explicit && update.error) {
                failure = update.error
                console.warn("chichuFan", update.error)
                return
            }
            dataNow = update
        } catch (e) {
            failure = "无法解析风扇读数"
        }
    }
    Process {
        id: watcher
        command: [root.tool, "watch", "--json"]
        stdout: SplitParser { onRead: line => root.receive(line, false) }
        onExited: if (root.awake) {
            root.dataNow = {error: "监控已断开"}
            retry.restart()
        }
    }
    Timer { id: retry; interval: 8000; onTriggered: if (root.awake) watcher.running = true }
    Component.onCompleted: watcher.running = awake
    onAwakeChanged: watcher.running = awake
    Process {
        id: action
        stdout: SplitParser { onRead: line => root.receive(line, true) }
        onExited: code => {
            if (code !== 0 && !root.failure) root.failure = "操作失败，请检查 ASense"
        }
    }
}
