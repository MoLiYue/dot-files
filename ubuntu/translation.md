# Hyprland 划词翻译与弹窗

本文记录 Ubuntu 22.04.5 LTS（amd64）和 Hyprland 0.57.2（Wayland）上的实际配置。

## 日常使用

| 应用 | 快捷键 | 操作 |
| --- | --- | --- |
| Pot 3.0.7 | `Super + Alt + T` | 先选中文字，再按快捷键直接翻译。Pot 需要在后台运行。 |
| Manggo 1.3.12 | `Super + Alt + M` | 打开输入翻译弹窗，粘贴或输入文字。也可以在托盘菜单中选择 **Input Translation**。 |

两个翻译窗口都以居中浮动方式打开。Pot 的弹窗设为 560 × 420，Manggo 使用应用自身的窗口大小。`Super + Shift + T` 仍用于打开主题选择器。

## Pot

- Pot 使用 GPL-3.0 许可。项目已归档，官方现在推荐 Manggo。 [Pot 源码](https://github.com/pot-app/pot-desktop) · [Pot 下载页](https://pot-app.com/en/download.html)
- Ubuntu 使用官方 amd64 `.deb` 中的程序和桌面资源做用户级安装，无需 sudo。程序在 `~/.local/bin/pot`，桌面启动项在 `~/.local/share/applications/pot.desktop`。可以从应用启动器或终端启动 `pot`。 [3.0.7 发布包](https://github.com/pot-app/pot-desktop/releases/tag/3.0.7)
- 在 Arch Linux 上，可使用 AUR 软件包 `yay -S pot-translation-bin`。 [Arch 安装说明](https://github.com/pot-app/pot-desktop/blob/master/README_EN.md#archmanjaro)
- 快捷键由 Hyprland 注册。它用 `wl-paste --primary --no-newline` 读取应用提供的 Wayland 主选区，再把文字交给 Pot 的本地接口 `http://127.0.0.1:60828/translate`。Pot 也提供 `/selection_translate`，当前配置通过 `wl-paste` 获取选区。图片、游戏画面等无法直接选中文字的内容可用 Pot 的截图 OCR，项目文档提供 Hyprland 下使用 `grim` 和 `slurp` 的方法。 [Pot 本地接口](https://github.com/pot-app/pot-desktop/blob/master/README_EN.md#external-calls) · [Wayland 截图说明](https://github.com/pot-app/pot-desktop/blob/master/README_EN.md#screenshot-doesnt-work)
- 初次测试中，内置 DeepL 接口返回版本过旧提示，其他几个默认服务也出现错误。当前启用的是 Yandex，实测将 `Merci beaucoup` 翻译为「非常感谢」。本机接口只负责接收文字，实际翻译由 Yandex 在线服务完成。

## Manggo

- Manggo 是 Pot 开发者推荐的后续应用，采用专有许可，提供免费版和付费版。官网仍将 Linux Wayland 支持标为适配中，本机验证了 1.3.12 可作为原生 Wayland 应用启动并显示浮动翻译窗。 [Manggo 官网](https://manggo.pylogmon.cn/) · [许可信息](https://pkg.bot/repos/aur/manggo)
- Ubuntu 使用官方 amd64 `.deb` 做用户级安装。程序和配套资源位于 `~/.local/opt/manggo/`，命令入口是 `~/.local/bin/manggo`，桌面启动项在 `~/.local/share/applications/manggo.desktop`。 [1.3.12 发布包](https://gitcode.com/Pylogmon/Manggo/releases/download/1.3.12/manggo_1.3.12_amd64.deb)
- 本机的桌面门户没有暴露 `GlobalShortcuts` 接口，所以由 Hyprland 处理快捷键。Manggo 运行时，脚本通过 D-Bus 调用托盘的 **Input Translation** 菜单项，依赖可用的托盘和当前英文菜单标签。没有找到托盘项时，脚本通过 `manggo -action input-translation` 启动弹窗。
- 冷启动测试中，`manggo -action input-translation -text 'Bonjour'` 能打开弹窗并完成翻译。运行中的实例未处理后续同类命令传入的文字，因此日常快捷键只打开输入框。自动划词工具栏在本机 Wayland 会话中的表现尚未验证。

## 配置位置与验证

| 文件 | 用途 |
| --- | --- |
| [`conf/keybindings/mykeybinding.lua`](../hypr/conf/keybindings/mykeybinding.lua) | 注册两个全局快捷键 |
| [`conf/windowrules/windowrule.lua`](../hypr/conf/windowrules/windowrule.lua) | 设置翻译弹窗的浮动和居中行为，以及 Pot 的窗口尺寸 |
| [`scripts/manggo-translate.py`](../scripts/manggo-translate.py) | 调用 Manggo 托盘菜单或启动输入翻译，使用系统 Python 3 和 `dbus-python` |

修改配置后运行 `hyprctl reload`，再用 `hyprctl configerrors` 检查配置。可用 `hyprctl binds` 查看快捷键，用 `hyprctl clients -j` 确认 Pot 的 `Translate` 和 Manggo 的 `Translation` 窗口显示为浮动。上述窗口和快捷键均已在本机会话中验证，Hyprland 未报告配置错误。
