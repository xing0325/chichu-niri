import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

// mutter#5335：输入法有未上屏内容时失焦，搜索框会一直以为自己有焦点，
// 之后再也拿不到真正的键盘焦点。真正设置一次焦点即可清掉这个错误状态。
export default class SearchFocusFix extends Extension {
    enable() {
        this._text = Main.overview.searchEntry.clutter_text;
        Main.overview.connectObject(
            'showing', () => this._repair(false),
            'hidden', () => this._repair(false), this);
        this._text.connectObject('text-changed', () => this._repair(true), this);
    }

    _repair(keep) {
        const stage = global.stage;
        const old = stage.get_key_focus();
        if (Main.modalCount > 1 || !this._text.has_key_focus() || old === this._text)
            return;
        if (keep && this._text.text === '')
            return;
        stage.set_key_focus(this._text);
        if (!keep)
            stage.set_key_focus(old);
        console.log('search-focus-fix: 已复位搜索框焦点');
    }

    disable() {
        Main.overview.disconnectObject(this);
        this._text?.disconnectObject(this);
        this._text = null;
    }
}
