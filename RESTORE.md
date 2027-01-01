# 换机恢复

2026-12 在 Acer Predator PHN16S-71（CachyOS，Intel 核显 + RTX 5060）上用的全部配置、脚本和主题。2027-01-01 从实机整份复制。没有在另一台机器上走过完整流程，请逐段来，每段做完先看效果。

## 仓库和实机的对应

| 仓库 | 实机 | 内容 |
| --- | --- | --- |
| `config/` | `~/.config/` | niri、DMS、xremap、Kitty、Alacritty、Fish、Fastfetch、Fcitx5、OLED 动画、JuhRadial、用户服务 |
| `local/` | `~/.local/` | 自己写的命令、启动器、输入法皮肤、GNOME 扩展、DMS 锁屏补丁、Spokenly 和腾讯会议的补丁源码 |
| `system/` | `/` | 改过的系统文件。要管理员权限，逐个核对后再放 |
| `gnome.dconf` | GNOME 设置库 | 快捷键、9 个工作区、触控板、电源 |
| `tools/` | `~/ai-dojo/` 下各目录 | [风扇控制、投屏、AI 桌面工具、人脸解锁配方](tools/README.md) |
| `codex/` | `~/.codex/` | 给 AI 的操作规则、两个技能、MCP 连接 |
| `packages/` | | 软件清单、另外手动装的软件、启用的服务 |
| `legacy/` | | [退役方案](legacy/README.md)，不要直接套用 |

主题、壁纸和配色在另一个仓库 [choose-life](https://github.com/xing0325/choose-life)，GNOME 和 niri 都引用它。

## 步骤

1. **放好两个仓库。** 很多配置写了绝对路径，位置要一致。

   ```bash
   mkdir -p ~/ai-dojo/awsome-chichu-CachyOS
   git clone https://github.com/xing0325/choose-life ~/ai-dojo/choose-life
   git clone https://github.com/xing0325/chichu-niri ~/ai-dojo/awsome-chichu-CachyOS/chichu-niri
   cd ~/ai-dojo/awsome-chichu-CachyOS/chichu-niri
   ```

2. **用户名不是 chichu 时**，先替换路径。

   ```bash
   grep -rlI /home/chichu config local gnome.dconf codex ~/ai-dojo/choose-life/niri ~/ai-dojo/choose-life/profiles | xargs sed -i "s|/home/chichu|$HOME|g"
   ```

3. **装软件。** 先删掉 `packages/official.txt` 里跟硬件走的包（nvidia、intel、内核、limine、chwd 等），再装。`howdy` 和 `python-dlib` 用 `tools/howdy-build/` 的配方，其余 AUR 包用 paru。

   ```bash
   sudo pacman -S --needed - < packages/official.txt
   ```

   不在仓库里的软件见 [packages/manual.md](packages/manual.md)。

4. **放配置。** 会覆盖同名文件，旧的自动留成 `文件名~`。

   ```bash
   cp -a --backup=simple config/. ~/.config/
   cp -a --backup=simple local/. ~/.local/
   ```

5. **放工具并接上命令。** 见 [tools/README.md](tools/README.md)。

6. **编译补丁。** 只在还用同一个软件时才需要。

   ```bash
   cd ~/.local/lib
   gcc -shared -fPIC -O2 spokenly-alert-toast.c -o libspokenly-alert-toast.so -ldl
   gcc -shared -fPIC -O2 $(pkg-config --cflags libevdev) spokenly-evdev-passive.c -o libspokenly-evdev-passive.so -ldl
   g++ -shared -fPIC -O2 wemeet-dark/theme.cc -o wemeet-dark/theme.so -ldl
   gcc -O2 ../opt/spokenly/src/spokenly-toast.c -o ../opt/spokenly/bin/spokenly-toast $(pkg-config --cflags --libs gtk+-3.0 gtk-layer-shell-0) -lm
   ```

7. **GNOME。** 从上游装 [Kimpanel](https://github.com/wengxt/gnome-shell-extension-kimpanel) 和 [Xremap](https://github.com/xremap/xremap-gnome) 扩展，仓库只存了 Kimpanel 的自定义配色 `user.css`。然后：

   ```bash
   glib-compile-schemas ~/.local/share/gnome-shell/extensions/desk-habits@local/schemas
   dconf load / < gnome.dconf
   cp ~/ai-dojo/choose-life/originals/trainspotting-grey-red.png ~/Pictures/Wallpapers/
   ```

   `choose-life@local` 扩展在 choose-life 仓库的 `themes/`，复制到同一个扩展目录。注销重登后生效。

8. **niri + DMS。** 用 `niri validate` 检查。`config/` 已经是换上 Choose Life 的状态，没有 `choose-life-niri off` 需要的原配置备份，想换别的外观直接改文件。插件和皮肤要自己链接：

   ```bash
   mkdir -p ~/.config/dms/plugins
   ln -s ~/ai-dojo/choose-life/niri/plugin ~/.config/dms/plugins/ChooseLife
   ln -s ~/ai-dojo/choose-life/niri/fcitx5/choose-life ~/.local/share/fcitx5/themes/choose-life
   ln -s ~/ai-dojo/choose-life/niri/look ~/.local/bin/choose-life-niri
   ```

9. **DMS 锁屏补丁。** `local/lib/dms-lock/` 只适用于 DMS 2.1.2。完整界面副本有 48 MB，没有入库。从同版本 DMS 取出界面放到 `~/.local/lib/dms-lock/ui/`，再执行 `patch -p1 < ../routing.patch` 和 `patch -p2 < ../post-lock.patch`（都在 `ui/` 里运行）。没有这份副本时，启动脚本会自动用原版界面。

10. **启用服务。** 对照 `packages/services-user.txt` 里的链接，用 `systemctl --user enable` 逐个启用。系统服务对照 `services-system.txt`。

## 只适合这台 Acer 的部分

`acer-wmi-predator.conf`、ASense 和 chichu-fan（风扇）、`howdy/config.ini` 里的红外摄像头路径、`dms-keys.kdl` 里的 `intel_backlight`、`system/etc/default/limine` 等引导配置。换了机器先别放。

## 东西都存在哪

这台 Acer 的内容分在三个仓库，外加原本就有自己仓库的项目。

| 找什么 | 去哪 |
| --- | --- |
| 配置、快捷键、脚本、工具、软件清单 | 本仓库 |
| 主题、壁纸、配色 | [choose-life](https://github.com/xing0325/choose-life) |
| Linux 上的 Obsidian 笔记、打字冥想原型和记录、视频转写脚本、Codex 对话、输入法个人词库、早期草稿和核验报告 | [chichu-linux-private](https://github.com/xing0325/chichu-linux-private)（私有，只有本人登录后能打开，里面的 README 写了每样怎么放回去） |
| 打字冥想插件 | [bpmmeditate](https://github.com/xing0325/bpmmeditate) |
| 量化终端 | [quant-terminal](https://github.com/xing0325/quant-terminal)、[quant-terminal-design](https://github.com/xing0325/quant-terminal-design) |

哪里都没存：密码和登录状态、代理订阅、人脸模板、Wi-Fi 配置、输入法逐字历史、微信聊天记录、游戏存档、量化终端的 `.env`、行情数据和 SDK。投屏脚本里的 Wi-Fi 标识和大屏名称换成了 `<填…>` 占位符。
