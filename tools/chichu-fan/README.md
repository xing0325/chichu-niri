# chichu-fan

当前用户共用的 ASense 客户端。运行 `chichu-fan status` 查看两路温度和转速，`--json` 输出结构化结果。用 `auto` 恢复自动，`max` 持续全速，`toggle` 仅在已知自动或全速时切换，`gui` 打开中文 ASense。切换后会重新读取固件。请先退出 ASense 的手动调速再换模式。

## 部署记录

2026-12-16 在 CachyOS 用 fladirm/asense 提交 3860157ce1f2b7a5148dd7d0966d68470dba2e82 的 Cargo.lock 和 packaging/arch/PKGBUILD.in 本地构建。用系统 pacman 安装 dkms、xdotool 和 asense 0.4.0-1，运行 asense-configure-user 配置单用户控制权限。归档包和安装前的 DMS 设置在 ~/.local/state/chichu-fan/20261216/。本地包不会自动跟随上游版本升级。内核升级后用 dkms status 检查模块。

~/.local/bin/chichu-fan 和 ~/.config/dms/plugins/ChichuFan 分别链接到这里的脚本和插件目录。DMS 启用 chichuFan，顶栏使用 chichuFan，控制中心使用 plugin_chichuFan。顶栏点击打开面板，右键打开 ASense。控制中心点击风扇展开详情。修改插件后运行 `dms ipc call plugins reload chichuFan`。

插件共享一个 watch 进程，锁屏时暂停。间隔 4 秒读 Acer 传感器，约 30 秒通过 ASense 0.4 的 DIAG PASSIVE 刷新模式。打开面板、执行切换时也会主动查询。协议版本变更后先验证 status。不要将 ASense 界面的均衡标签视为本机档位实测结果。

## 撤销

1. 先运行 `chichu-fan auto`。在 DMS 移除顶栏和控制中心的风扇组件，将运行中应用恢复到 7 列，再禁用 chichuFan。原配置见 settings.before.json。保留之后新增的设置。
2. 如需卸载，移除上面两条用户链接。运行 `sudo pacman -R asense`，检查 /etc/modprobe.d/acer-wmi-predator.conf 仍只有本次的一行参数后移走该文件，重启恢复 Acer 默认参数。保留其他模块或程序仍需的 dkms 和 xdotool。
