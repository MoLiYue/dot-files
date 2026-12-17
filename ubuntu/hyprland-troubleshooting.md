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
- Waybar 主窗口圆角发黑或闪烁已确认与“有效圆角 + 100% 不透明背景”的组合有关；把窗口底色改为 99% 不透明后消失。这不是主题颜色链接错误，详见[圆角黑边与闪烁](#waybar-主窗口圆角黑边与闪烁)。其他配色异常仍可检查 `waybar/colors.css` 是否指向当前 `theme-current` 的实际主题文件。 [Waybar 样式](../waybar/style.css) · [主题启动脚本](../scripts/desktop-ui.sh)
- 鼠标指针使用 **Bibata Modern Ice 2.0.7**，大小 `24`。主题存放于 `~/.local/share/icons/Bibata-Modern-Ice`，通过 [Hyprland 环境配置](../hypr/conf/environments/default.lua) 设置 `XCURSOR_THEME`、`XCURSOR_SIZE` 和搜索路径。旧终端启动的新 Kitty 也可通过 `~/.icons/default/index.theme` 的 `Inherits=Bibata-Modern-Ice` 找到主题，`~/.icons/` 中另有指向主题目录的链接。
- Firefox Snap 使用自己的图标目录。本机安装了 `bibata-modern-ice-cursor`，并用 `sudo snap connect firefox:icon-themes bibata-modern-ice-cursor:icon-themes` 接入主题。实测新 Kitty 读取了箭头和文本指针，Firefox Snap 内的 GTK 也报告了正确的主题和大小。已有进程可能仍缓存旧指针，验证时要启动新的 Kitty 进程，并通过 Firefox 菜单完全退出后重开。 [Bibata Snap](https://github.com/Gabbajoe/bibata-modern-ice-cursor)

### Waybar 主窗口圆角黑边与闪烁

2026-12-17 在 Ubuntu 22.04、Nix 打包的 **Hyprland 0.57.2 + Waybar 0.16.0** 上实测。显卡为 Intel UHD 630，显示器为 1920 × 1080、缩放 1。Waybar 主窗口四角大部分时间看起来发黑，有时不停闪烁；Grim 截图中同一区域却是透明的（角落像素为 `srgba(0,0,0,0)`）。

配置中的 `*` 选择器给 `window#waybar` 提供了 `15px` 圆角，而窗口背景 `shade(@base, 0.9)` 是完全不透明的。截图与实画面不同，说明不是 CSS 圆角值本身在变化，而是实际合成与截图捕获走了不同的渲染路径。把背景稍微改为透明后问题立即消失，确认直接触发条件是**有效圆角与 100% 不透明窗口背景的组合**。修复效果与 GTK/Wayland 的 opaque region（不透明区域）以及 Hyprland 的遮挡/重绘路径相符，但尚未通过源码或逐帧调试把故障定位到某个具体函数。

修复是在 [`waybar/style.css`](../waybar/style.css) 的普通窗口规则及 `empty`、`solo`、`termite` 规则中统一使用 99% 不透明底色：

```css
window#waybar {
    color: @text;
    /* A fully opaque layer surface makes Hyprland clip its rounded corners incorrectly. */
    background-color: alpha(shade(@base, 0.9), 0.99);
    border: none;
}

window#waybar.empty,
window#waybar.solo,
window#waybar.termite {
    background-color: alpha(shade(@base, 0.9), 0.99);
    border: none;
}
```

视觉上与原来的颜色基本一致，但可避免整个 layer surface 被当成完全不透明表面。不要把所有模块背景都改成透明，也不需要删除圆角。`waybar/config.jsonc` 已启用 `reload_style_on_change`，保存 CSS 后即会热重载；本次修改后黑角和闪烁均已消失。

#### 为什么 Arch Linux 上可能没有遇到

这不表示 Arch Linux 或 Ubuntu 其中之一必然有问题，也不能据此认定是 Nix 打包缺陷。需要区分配置差异与渲染环境差异：

1. **旧版配置本身可能没有触发条件。** 仓库提交 `4426f6b` 之前，全局圆角写成了 `border-radius: 15;`，缺少 GTK CSS 所需的 `px`，该声明无效；`window#waybar.empty` 也曾使用透明背景。这个提交才把全局圆角改为 `15px`，并把普通及部分状态的窗口底色统一为完全不透明的 `shade(@base, 0.9)`。如果 Arch 当时仍使用旧版配置，主窗口就没有同样的“有效圆角 + 全不透明背景”组合。可用 `git show 4426f6b^:waybar/style.css` 和 `git show 4426f6b:waybar/style.css` 对比。
2. **即使配置完全相同，渲染栈仍不同。** 当前 Ubuntu 上的 Hyprland 和 Waybar 来自 Nix，并携带自己的依赖。Arch 可能使用不同的 Hyprland、Waybar、GTK、Mesa 和 Aquamarine 版本或补丁，GPU 与驱动也可能不同。这些差异会改变 opaque region、遮挡剔除、硬件光标及重绘时序。
3. **问题具有间歇性。** 圆角区域是否在某一帧变黑，取决于后台窗口、壁纸、模块更新和表面重绘状态。Arch 上暂时没有出现，不等于代码路径一定不同；反过来，在 Ubuntu 上可复现也不等于所有 Ubuntu 都能复现。
4. **其他配置也可能避开问题。** 背景 Alpha 小于 1、不同的 layer rule、显示器缩放或 Waybar 高度都可能改变触发结果。本机没有为 `waybar` 配置 `blur` layer rule，因此不能把这次问题归因于 Waybar 模糊规则。

上游曾修复过表现相近的[全不透明 dock 圆角渲染问题](https://github.com/hyprwm/Hyprland/issues/8889)，也记录过 [Waybar 透明区域闪烁](https://github.com/hyprwm/Hyprland/issues/9330)和[圆角背景异常](https://github.com/Alexays/Waybar/issues/3850)。这些记录支持它属于同一类渲染问题，但不能仅凭症状认定当前故障就是某个旧问题回归。

若 Arch 也复现，先应用同样的 `0.99` 修复。若要在两台机器继续定位底层原因，应对比以下信息，而不是只比较发行版名称：

```bash
waybar --version
hyprctl version
hyprctl systeminfo
hyprctl monitors -j
readlink -f "/proc/$(pgrep -x waybar)/exe"
```

### Waybar 的 Kitty 工具窗口自动最大化

2026-12-17 实测：点击 Waybar 的日历、CPU、温度、GPU、网络或音量模块后，原本应在右上角浮动的 Kitty 窗口变成了接近全屏的大窗口。`hyprctl clients -j` 显示窗口虽然已经匹配 `waybar-tool` 并处于浮动状态，但 `fullscreen`/`fullscreenClient` 为 `1`，因此 `size` 和 `move` 规则没有产生预期效果。

根因不是 Waybar 的点击命令，而是 Kitty 的窗口状态记忆。本机通过 `~/.local/bin/kitty` 使用 **Kitty 0.51.1**；从 **0.51.0** 开始，[`remember_window_size`](https://sw.kovidgoyal.net/kitty/conf/#opt-kitty.remember_window_size) 除窗口尺寸外还会记住最大化状态。本机 [`kitty/kitty.conf`](../kitty/kitty.conf) 设置了 `remember_window_size yes`，所以某个 Kitty 被记成最大化后，新启动的 Waybar 工具窗口也会恢复该状态。Kitty/Hyprland 组合的同类问题已有[上游问题记录](https://github.com/kovidgoyal/kitty/issues/10442)。

修复是在 [`hypr/conf/windowrules/windowrule.lua`](../hypr/conf/windowrules/windowrule.lua) 的 `waybar-tool` 和 `waybar-network` 两条规则中分别加入：

```lua
fullscreen_state = "0 0",
```

这只强制 Waybar 工具窗口启动时不最大化，保留普通 Kitty 的尺寸记忆。修改后运行：

```bash
hyprctl reload
hyprctl configerrors
```

验证时，即使运行 `kitty --class waybar-tool --start-as maximized sh -c 'sleep 20'`，窗口仍保持右上角浮动，位置为 `[1184, 56]`、尺寸为 `[720, 480]`，且 `hyprctl configerrors` 无输出。无需重启 Waybar。

如果普通 Kitty 也不应恢复最大化状态，可额外把 `kitty/kitty.conf` 中的 `remember_window_size yes` 改为 `no`，但这样会同时关闭窗口尺寸记忆；只为修复 Waybar 工具窗口时不需要修改该选项。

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
