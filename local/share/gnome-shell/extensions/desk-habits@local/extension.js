import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import Shell from 'gi://Shell';
import Meta from 'gi://Meta';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {SelectArea} from 'resource:///org/gnome/shell/ui/screenshot.js';

async function shot(i) {
    if (Main.sessionMode.isLocked) return;
    const s = new Shell.Screenshot();
    const stream = Gio.MemoryOutputStream.new_resizable();
    if (i%3 === 0) {
        const a = await new SelectArea().selectAsync();
        if (!a || Main.sessionMode.isLocked) return;
        await s.screenshot_area(a.x,a.y,a.width,a.height,stream);
    } else if (i%3 === 1) await s.screenshot_window(true,false,stream);
    else await s.screenshot(false,stream);
    stream.close(null);
    if (Main.sessionMode.isLocked) return;
    const bytes = stream.steal_as_bytes();
    St.Clipboard.get_default().set_content(St.ClipboardType.CLIPBOARD,'image/png',bytes);
    if (i>=3) {
        const dir = GLib.get_home_dir()+'/stolenshots';
        GLib.mkdir_with_parents(dir,0o700);
        const name = GLib.DateTime.new_now_local().format('stolenshot_%Y%m%d_%H%M%S_%f.png');
        Gio.File.new_for_path(dir+'/'+name).replace_contents_bytes_async(bytes,null,false,Gio.FileCreateFlags.PRIVATE,null,(f,r)=>f.replace_contents_finish(r));
    }
}
function focus(dx,dy) {
    const cur=global.display.focus_window;
    if (!cur) return;
    const a=cur.get_frame_rect();
    let score=Infinity, best=null;
    for (const w of global.display.get_tab_list(Meta.TabList.NORMAL,global.workspace_manager.get_active_workspace())) {
        if (w===cur || w.minimized) continue;
        const b=w.get_frame_rect(), x=b.x-a.x+(b.width-a.width)/2,y=b.y-a.y+(b.height-a.height)/2;
        const dist=x*dx+y*dy, cost=dist+2*Math.abs(x*dy-y*dx);
        if (dist>0 && cost<score) { best=w; score=cost; }
    }
    if (best) Main.activateWindow(best);
}
export default class Habits extends Extension {
    enable() {
        this.keys=[];
        const settings=this.getSettings();
        const bind=(key,fn)=>{
            Main.wm.addKeybinding(key,settings,Meta.KeyBindingFlags.NONE,Shell.ActionMode.NORMAL,fn);
            this.keys.push(key);
        };
        for (let i=0;i<6;i++) bind('capture-'+i,()=>shot(i).catch(e=>console.error(e)));
        for (const [k,x,y] of [['h',-1,0],['j',0,1],['k',0,-1],['l',1,0]]) bind('focus-'+k,()=>focus(x,y));
        bind('back-workspace',()=>{if(this.previous) this.previous.activate(global.get_current_time());});
        this.current=global.workspace_manager.get_active_workspace();
        this.handler=global.workspace_manager.connect('active-workspace-changed',()=>{
            this.previous=this.current;
            this.current=global.workspace_manager.get_active_workspace();
        });
    }
    disable() {
        global.workspace_manager.disconnect(this.handler);
        this.previous=this.current=null;
        for (const k of this.keys) Main.wm.removeKeybinding(k);
    }
}
