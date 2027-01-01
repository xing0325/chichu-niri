import Gio from 'gi://Gio';
import Meta from 'gi://Meta';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const xml = `<node><interface name="local.DesktopControl">
<method name="State"><arg type="s" direction="out"/></method>
<method name="Focus"><arg type="u" direction="in"/></method>
<method name="Workspace"><arg type="u" direction="in"/></method>
</interface></node>`;

function windows() {
    if (Main.sessionMode.isLocked || Main.sessionMode.currentMode !== 'user')
        throw new Error('Desktop unavailable');
    return global.display.get_tab_list(Meta.TabList.NORMAL_ALL, null)
        .filter(w => !w.skip_taskbar && w.get_workspace());
}

export default class DesktopControl extends Extension {
    enable() {
        this.bridge = Gio.DBusExportedObject.wrapJSObject(xml, this);
        this.bridge.export(Gio.DBus.session, '/local/DesktopControl');
    }
    disable() {
        this.bridge.unexport();
        this.bridge = null;
    }
    State() {
        const wm = global.workspace_manager;
        return JSON.stringify({windows: windows().map(w => ({
            id: w.get_stable_sequence(), app: w.get_wm_class(),
            workspace: w.get_workspace().index()+1, focused: w === global.display.focus_window
        })), workspace: wm.get_active_workspace_index()+1,
        count: wm.n_workspaces, overview: Main.overview.visible});
    }
    Focus(id) {
        const w = windows().find(w => w.get_stable_sequence() === id);
        if (!w || Main.overview.visible) throw new Error('Focus unavailable');
        Main.activateWindow(w);
    }
    Workspace(index) {
        windows();
        const wm = global.workspace_manager;
        if (index < 1 || index > wm.n_workspaces || Main.overview.visible)
            throw new Error('Workspace unavailable');
        wm.get_workspace_by_index(index-1).activate(global.get_current_time());
    }
}
