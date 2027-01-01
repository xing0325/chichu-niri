# 工具

| 目录 | 放到 | 用途 |
| --- | --- | --- |
| [chichu-fan](chichu-fan/README.md) | `~/ai-dojo/awsome-chichu-CachyOS/chichu-fan` | Acer 风扇命令和 DMS 顶栏插件，含散热实测数据 |
| [desktop-tools](desktop-tools/GNOME.md) | `~/ai-dojo/awsome-chichu-CachyOS/desktop-tools` | 让 AI 在独立桌面里操作，本人可旁观、暂停 |
| [lan-cast](lan-cast/README.md) | `~/ai-dojo/lan-cast` | 局域网投屏、遥控安卓大屏、Moonlight 按次解锁 |
| howdy-build | 任意 | 人脸解锁 Howdy 和 CPU 版 dlib 的打包配方，红外摄像头检查脚本 |
| juhradial | 任意 | 《只狼》鼠标键位、等待蓝牙鼠标的服务覆盖 |

放好后接上命令：

```bash
A=~/ai-dojo/awsome-chichu-CachyOS
ln -s $A/chichu-fan/chichu-fan ~/.local/bin/chichu-fan
ln -s $A/chichu-fan/ChichuFan ~/.config/dms/plugins/ChichuFan
ln -s ~/ai-dojo/lan-cast/horion-remote ~/.local/bin/horion
ln -s ~/ai-dojo/lan-cast/horion-cast ~/.local/bin/horion-cast
ln -s ~/ai-dojo/lan-cast/horion-stop ~/.local/bin/horion-stop
```

`desktop-tools` 只存了自己写的部分。体积大的第三方文件要重新装：`pw/` 里运行 `npm ci`，Node 放 `node/`，Kitsune 放 `kitsune-env/`，无窗口 Sway 的来源和版本见 `background/README.md`，GNOME 版 wayland-mcp 按 `GNOME.md` 打补丁编译。
