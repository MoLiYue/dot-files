# Ubuntu 上的 Hyprland 部署与排障记录

实测环境为 Ubuntu 22.04.5 LTS（x86_64）和 Hyprland 0.57.2。文中的版本是本机排障时使用的版本。

## 安装与登录

- 本机在 Ubuntu 上用 Nix 用户配置安装 Hyprland 及部分桌面工具，保留 Ubuntu 的 APT 和 Snap。GDM 的会话文件为 `/usr/share/wayland-sessions/hyprland-nix.desktop`，通过 `/usr/local/bin/start-hyprland-ubuntu` 启动。启动器把 Nix 配置的 `bin` 和 `share` 放入会话的 `PATH` 与 `XDG_DATA_DIRS`。
- 从仓库根目录执行 `git submodule update --init --recursive` 和 `./install.sh` 部署配置。Hyprland 读取的是 [`hypr/hyprland.lua`](../hypr/hyprland.lua) 及其 Lua 模块。修改后运行 `hyprctl reload` 和 `hyprctl configerrors`。登录失败时从 TTY 检查 GDM 日志、会话启动器与程序路径。本次早期崩溃的具体触发原因没有得到确认。
- Kitty 使用 Ubuntu 的 `/usr/bin/kitty`（0.21.2），`Super + Enter` 启动。应用安装时跳过了 Zen Browser，而当前 `Super + B` 仍绑定 `zen-browser`，Firefox 可通过应用菜单启动。Ubuntu 的默认图形文件管理器是 Nautilus，仓库的 `Super + E` 在 Kitty 中启动 Yazi。

## Waybar、字体与鼠标指针

- 保留 Arch 上使用的原字符。Waybar 按 JetBrains Mono、Symbols Nerd Font 和 FontAwesome 等字体回退，Kitty 的主字体为 FiraCode Nerd Font Mono。缺少有线网络图标 `` 或内存图标 `` 时，可用 `fc-list ':charset=f796' family` 和 `fc-list ':charset=f538' family` 查找覆盖原码位的字体。tmux 图标同样先核对码位和 Kitty 的字体覆盖。安装与校验步骤见 [Ubuntu 字体和图标指南](README.md#字体与图标)。
- Waybar 的 CPU 百分比由内置 `cpu` 模块采集，点击后打开 **htop**。CPU、温度、GPU 和网络模块的详情工具分别为 `htop`、`s-tui`、`nvtop` 和 `nmtui`。这些工具在右上角的浮动 Kitty 窗口中打开。网络使用 `waybar-network` 类和 `1000 × 640` 尺寸，其余工具使用 `waybar-tool` 类和 `720 × 480` 尺寸。htop 报终端类型错误时，检查 `command -v htop`、`$TERM` 和 `infocmp "$TERM"`。本机使用 htop 3.5.3，`xterm-kitty` 的 terminfo 可查询。
- 右栏隐藏了 Caps Lock、Num Lock、亮度和电源模式，保留电池模块。当前机器的 `/sys/class/power_supply` 只有外设电池 `hidpp_battery_0`，没有 `BAT0` 或 `BAT2`，因此没有笔记本电池读数。亮度脚本先检查 `/sys/class/backlight`，再尝试 `ddcutil`。GPU 脚本在没有 `gpu_busy_percent` 时使用 `nvtop --snapshot --no-processes`，已在本机 Intel UHD 630 上读到利用率。系统时区为 `Pacific/Auckland`，Waybar 同时显示奥克兰 `AKL` 和上海 `SHA`。
- Waybar 圆角泛黑时先检查主题是否已恢复，以及 `waybar/colors.css` 是否指向当前 `theme-current` 的实际主题文件。会话启动脚本在启动 Waybar 前恢复主题并刷新颜色链接。偶发黑角的具体触发条件仍未确认。 [Waybar 模块](../waybar/modules.jsonc) · [主题启动脚本](../scripts/desktop-ui.sh)
- 鼠标指针使用 **Bibata Modern Ice 2.0.7**，大小 `24`。主题存放于 `~/.local/share/icons/Bibata-Modern-Ice`，通过 [Hyprland 环境配置](../hypr/conf/environments/default.lua) 设置 `XCURSOR_THEME`、`XCURSOR_SIZE` 和搜索路径。旧终端启动的新 Kitty 也可通过 `~/.icons/default/index.theme` 的 `Inherits=Bibata-Modern-Ice` 找到主题，`~/.icons/` 中另有指向主题目录的链接。
- Firefox Snap 使用自己的图标目录。本机安装了 `bibata-modern-ice-cursor`，并用 `sudo snap connect firefox:icon-themes bibata-modern-ice-cursor:icon-themes` 接入主题。实测新 Kitty 读取了箭头和文本指针，Firefox Snap 内的 GTK 也报告了正确的主题和大小。已有进程可能仍缓存旧指针，验证时要启动新的 Kitty 进程，并通过 Firefox 菜单完全退出后重开。 [Bibata Snap](https://github.com/Gabbajoe/bibata-modern-ice-cursor)

## tmux 与终端差异

本机 tmux 客户端和正在运行的服务端均为 **3.8**，二进制位于 `~/.local/bin/tmux`。Ubuntu APT 的 3.2a 已移除。即使同一个 Kitty 通过 SSH 连接 Arch 时显示正常，Ubuntu 本地的 tmux 服务端仍独立加载配置和插件。排查时在两个系统上比较有效选项，包括状态栏、窗格边框、布局和终端类型。

```bash
type -a tmux
tmux -V
tmux display-message -p 'server=#{version} configs=#{config_files}'
tmux show-options -g | rg '^(status-(left|right)|@catppuccin)'
tmux show-options -gw | rg '^pane-(border|active-border)'
tmux list-windows -F '#{window_index} #{window_layout}'
```

`install.sh` 通过临时 socket 安装 TPM 插件，已有 tmux 会话可以继续运行。TPM 负责安装和加载插件，Catppuccin 设置配色与状态栏，tmuxifier 根据布局文件创建窗口和窗格。配置可用 `tmux source-file ~/.config/tmux/tmux.conf` 重载，修改 tmuxifier 布局后应以新会话验证。出现 `ssh-copy-id` 的 `No identities found` 时，先检查 `~/.ssh` 中是否已有公钥。没有密钥时可用 `ssh-keygen -t ed25519` 生成，然后运行 `ssh-copy-id -i ~/.ssh/id_ed25519.pub -p 2222 用户名@主机`。

## 输入法、锁屏与窗口规则

- Fcitx5 由 Hyprland 启动。GTK 使用原生 Wayland 文本输入，Qt 使用 `QT_IM_MODULE=fcitx`，XWayland 兼容路径通过 `XMODIFIERS=@im=fcitx`。排查输入法时检查 `pgrep -x fcitx5`、`fcitx5-diagnose`，并重开测试应用。候选框主题由 Fcitx5 的 Classic UI 配置控制，本机为 Catppuccin Mocha Mauve。候选框圆角尚未单独实测确认。
- `Super + Shift + L` 启动 Hyprlock，使用当前 Ubuntu 用户的登录密码解锁。本机有 `/etc/pam.d/hyprlock` 并使用 `pam_unix.so`。密码被拒时检查键盘布局、Caps Lock 和 PAM 日志。物理键盘偶发单击产生两次输入，尚未定位到硬件、输入事件或终端，不能据此认定是按键长按重复。
- Firefox 新窗口进入工作区 **2**，企业微信进入 **3**，RustDesk 进入 **9**。`Super + Shift + S` 通过 Slurp、Grim 和 Satty 选择区域并标注。Satty 已实测在当前工作区居中浮动，适用于普通启动和截图快捷键。 [窗口规则](../hypr/conf/windowrules/windowrule.lua) · [快捷键](../hypr/conf/keybindings/mykeybinding.lua)

## 企业微信与屏幕共享

企业微信通过 Wine 使用 X11 的 XIM 输入法。重启 XWayland 后如果企业微信无法输入中文，可用 `xprop -root XIM_SERVERS` 检查当前 X11 显示是否注册了 `@server=fcitx`。缺少注册时，在 Hyprland 会话中运行 `fcitx5 -r -d`。本机已验证重新注册后 Deepin Wine 可以连接 XIM。

1. **应用点开后没有窗口。** 旧菜单项绕过 Deepin Wine 的包启动器直接运行 `WXWork.exe`，漏加载企业微信随包提供的兼容库。已恢复 `com.qq.weixin.work.deepin`（`5.0.10.6015deepin3`），将用户菜单项改为调用 `/opt/apps/com.qq.weixin.work.deepin/files/run.sh`，继续使用原来的 Wine 前缀 `~/.deepinwine/Deepin-WXWork`。
2. **进程运行但 Hyprland 看不到窗口。** Ubuntu 自带的 XWayland 22.1.1 在当时的 Hyprland 会话里连 `xmessage` 都无法显示。将 XWayland 24.1.15 安装到 Hyprland 使用的 Nix 用户配置后，已实测 `xmessage` 和企业微信都能映射到 Hyprland。需要确认实际运行的版本时，可用 `ps -C Xwayland -o pid,ppid,args` 查进程，再用 `readlink /proc/PID/exe` 核对二进制。
3. **窗口外出现最大化条、左上角托盘或暗边。** 最大化条是企业微信额外创建的 28 像素高窗口。左上角的 `160 × 20` 浮动托盘来自 Wine 的 `explorer.exe`。登录窗和登录后的主窗口分别创建每边多 36 和 18 像素的阴影窗口。Hyprland 隐藏这些辅助窗口，关闭企业微信的合成器阴影，保留窗口圆角。
4. **内置会议里的共享预览发黑。** 本机日志显示 Windows DXGI 捕获返回 `0x80004001`，随后降级到 GDI。Wine 经 XWayland 的这条捕获路径无法读取完整的 Hyprland 桌面。已将 Hyprland 的 portal 重新指向实际桌面会话，并确认 portal 与 PipeWire 服务在线，企业微信内置会议仍走 Windows 捕获路径。若必须在内置会议里共享整个桌面，可用登录界面的 **Ubuntu on Xorg** 重新打开企业微信，再检查预览。该会话已安装，端到端共享尚未验证。若邀请链接或会议号支持独立客户端，可通过支持 Wayland 捕获的腾讯会议客户端加入同一会议。 [企业微信 Wayland 兼容问题](https://github.com/pujx233/wecom-linux) · [腾讯会议 Wayland 打包说明](https://github.com/flathub/com.tencent.wemeet)

检查 portal 服务与激活环境可运行以下命令。测试嵌套 compositor 后尤其需要确认 `WAYLAND_DISPLAY` 仍指向当前桌面的 socket。

```bash
systemctl --user is-active pipewire xdg-desktop-portal xdg-desktop-portal-hyprland
printf '%s\n' "$WAYLAND_DISPLAY"
systemctl --user show-environment | rg '^WAYLAND_DISPLAY='
```
