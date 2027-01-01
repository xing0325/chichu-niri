import Quickshell
import Quickshell.Wayland
ShellRoot {
    id: root
    function run(action: string) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/oled-screensaver-ctl", action])
    }
    IdleMonitor {
        timeout: 150
        respectInhibitors: true
        onIsIdleChanged: root.run(isIdle ? "idle" : "stop")
    }
    IdleMonitor {
        timeout: 301
        respectInhibitors: true
        onIsIdleChanged: if (isIdle) root.run("stop")
    }
}
