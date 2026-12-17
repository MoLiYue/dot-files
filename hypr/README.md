# Hyprland 桌面配置

这份文档记录当前 Arch Linux 设备上实际使用的 Hyprland 桌面组件、启动关系、快捷键，以及 Waybar 可以唤起的软件。

状态说明：

- ✅ 已安装并正在使用
- ⚠️ 有配置，但当前缺少依赖、资源或后台服务
- ❌ 当前没有安装或启用

## 当前桌面结构

```text
Hyprland ✅
├── Waybar ✅                         状态栏 / 软件入口 / 系统控制
│   ├── 左侧
│   │   ├── Media ⚠                  mediaplayer.py 缺失
│   │   ├── App Menu ✅               点击启动 Rofi
│   │   ├── Taskbar ✅                左键聚焦窗口，中键关闭窗口
│   │   └── 当前窗口标题 ✅
│   ├── 中间
│   │   └── Workspaces ✅             点击切换工作区
│   └── 右侧
│       ├── MPD ✅                    显示当前播放曲目
│       ├── 音频 ✅                   点击打开 Kitty + pacmixer
│       ├── 网络 ✅                   点击打开 Kitty + nmtui
│       ├── 电源模式 ⚠               power-profiles-daemon 缺失
│       ├── 温度 ✅                   点击打开 Kitty + s-tui
│       ├── 背光 ⚠                   配置的 acpi_video1 设备不存在
│       ├── 键盘状态 ✅
│       ├── 电池 ⚠                   当前设备没有 BAT0/BAT2
│       ├── Hardware 折叠组
│       │   ├── 磁盘 ✅               仅显示
│       │   ├── CPU ✅                点击打开 Kitty + htop
│       │   ├── 内存 ✅               仅显示
│       │   └── GPU ✅                点击打开 Kitty + nvtop
│       ├── 电源按钮 ✅               点击打开 wlogout
│       ├── 时钟 ✅
│       └── Tray ✅                   后台程序提供的动态入口
├── Rofi ✅                           应用启动器，Super + R
├── SwayNC ✅                         通知守护进程 + 通知中心
├── awww ✅                           壁纸守护进程，支持动画过渡
├── Hypridle ⚠                       有配置，但程序和服务未启用
├── Hyprlock ✅                       锁屏，Super + Shift + L
├── Hyprpolkitagent ✅                图形密码授权窗口，只运行一个代理
├── Grim + Slurp + Satty ✅           区域截图与标注
├── Wlogout ✅                        会话和电源菜单
├── Fcitx5 ✅                         输入法
├── PipeWire + WirePlumber ✅         音频服务
├── XDG Desktop Portal ⚠             缺少 Hyprland portal 后端
└── 自定义 Lua / Shell 脚本 ✅
```

## 配置入口

`~/.config/hypr` 链接到仓库中的 `hypr/`，当前入口是 Lua 配置：

```text
hypr/
├── hyprland.lua                     主配置入口
├── ../themes/catppuccin-mocha/apps/ 默认 Catppuccin Mocha 应用配色
├── hyprtoolkit.conf                 Hyprland Toolkit 的 Catppuccin 配色
├── hyprlock.conf                    锁屏界面
├── hypridle.conf                    空闲、锁屏、熄屏和挂起规则
├── waybar.sh                        启动 Waybar并监听配置变化
├── xdg-desktop-portal-hyprland.sh   Portal 启动脚本
└── conf/
    ├── autostart.lua                会话自启动项
    ├── inputdevice.lua              输入设备
    ├── cursor.conf                  光标
    ├── animations/                  动画
    ├── environments/                环境变量
    ├── keybindings/                 快捷键
    ├── monitors/                    显示器
    ├── windowrules/                 窗口规则
    └── workspaces/                  工作区
```

`hyprland.conf` 是尚未纳入当前 Lua 入口的旧配置残留；维护时应优先修改 `hyprland.lua` 和 `conf/` 下的模块。

## 会话启动关系

Hyprland 启动后由 `conf/autostart.lua` 拉起：

```text
Hyprland
├── systemctl --user start hyprpolkitagent.service
├── systemctl --user start mpd.service
├── swaync
├── wallpaper.sh (awww-daemon + restore wallpaper)
├── fcitx5 -d --replace
├── fcitx5-remote -r
├── xdg-desktop-portal-hyprland.sh
└── waybar.sh
```

`hyprpolkitagent` 是应用执行系统管理操作时弹出的密码授权窗口。KDE 的 Polkit Agent 虽然随 KDE 安装，但当前没有同时运行，因此不会出现两个密码窗口互相竞争。

Portal 启动脚本会尝试启动 `/usr/lib/xdg-desktop-portal-hyprland`，但当前设备没有安装该后端。现有的 `xdg-desktop-portal` 和 GTK 后端无法完整提供 Hyprland 下的屏幕共享；需要安装并启用 `xdg-desktop-portal-hyprland` 后再验证。

## Waybar 软件入口

Waybar 不只是状态显示栏，也是当前桌面的快捷控制入口。

| 模块 | 操作 | 实际效果 | 当前状态 |
| --- | --- | --- | --- |
| Taskbar | 左键 | 聚焦选中的运行中窗口 | ✅ |
| Taskbar | 中键 | 关闭选中的窗口 | ✅ |
| Workspaces | 左键 | 切换到对应工作区 | ✅ |
| 音频 | 左键 | `kitty pacmixer` | ✅ |
| 网络 | 左键 | `kitty nmtui` | ✅ |
| 温度 | 左键 | `kitty s-tui` | ✅ |
| CPU | 左键 | `kitty htop` | ✅ |
| GPU | 左键 | `kitty nvtop` | ✅ |
| 电源按钮 | 左键 | `wlogout` | ✅ |
| Tray | 由托盘应用决定 | 打开相应后台应用菜单 | ✅ 动态 |

这些点击入口使用的 `kitty`、`pacmixer`、`nmtui`、`s-tui`、`htop`、`nvtop` 和 `wlogout` 都已安装。

### Waybar 当前未生效的入口

- `custom/appmenu` 已经放在左侧模块列表中，但 `modules.jsonc` 没有对应定义，所以当前不会显示，也不能点击启动 Rofi。键盘入口 `Super + R` 仍然正常。
- `custom/media` 依赖 `~/.config/waybar/mediaplayer.py`，但脚本缺失。`playerctl` 已安装，可以作为补回媒体模块时的基础。
- Bluetooth 模块已有 `blueman-manager` 点击命令，但没有加入右侧模块列表，而且 `blueman-manager` 当前未安装。
- `pavucontrol` 已安装，但音频模块现在选择打开 `pacmixer`；配置中只保留了注释形式的 `pavucontrol` 命令。
- MPD 模块已加入 Waybar，`mpd` 后台由 systemd user service 在会话启动时拉起，rmpc 作为 TUI 客户端。
- 电源模式模块缺少 `power-profiles-daemon`；背光和电池模块引用的硬件在当前设备上不存在。

### Wlogout

Waybar 的电源按钮会打开 Wlogout。当前使用系统默认布局：

```text
Wlogout
├── Lock        loginctl lock-session
├── Hibernate   systemctl hibernate
├── Logout      loginctl terminate-user $USER
├── Shutdown    systemctl poweroff
├── Suspend     systemctl suspend
└── Reboot      systemctl reboot
```

Wlogout 目前没有用户级样式配置，仍是系统默认的深色紫色外观，不属于 Catppuccin 配色。

## 常用快捷键

| 快捷键 | 功能 |
| --- | --- |
| `Super + Return` | 打开 Kitty |
| `Super + R` | 打开 Rofi 应用启动器 |
| `Super + E` | 在 Kitty 中打开 Yazi |
| `Super + B` | 打开 Zen Browser |
| `Super + Shift + L` | 启动 Hyprlock |
| `Super + Shift + T` | 打开主题选择器 |
| `Super + Shift + W` | 打开壁纸选择器 |
| `Super + Q` | 关闭窗口 |
| `Super + V` | 切换浮动窗口 |
| `Super + 1..0` | 切换工作区 |
| `Super + Shift + 1..0` | 将窗口移动到工作区 |
| `Super + C` | 显示或隐藏 `magic` 特殊工作区 |
| `Super + Shift + C` | 将窗口移入 `magic` 特殊工作区 |
| `F1` | 使用 Hyprshot 截取整个输出 |
| `Shift + F1` | 使用 Hyprshot 截取区域 |
| `Super + Shift + S` | 使用 Grim、Slurp 和 Satty 截图并标注 |

## 主题与配色

完整的主题、壁纸轮播、tmux／Neovim／lualine／Fcitx 5 联动和排查说明见
[统一主题、壁纸与应用配色](../docs/theme-and-wallpaper.md)。本节保留桌面侧结构速览。

所有组件都从统一入口 `~/.config/theme-current/` 读取颜色。默认主题是仓库内
`themes/catppuccin-mocha/apps/`，其中为每个应用提供独立的颜色适配文件：

```text
themes/catppuccin-mocha/apps/
├── waybar.css
├── rofi.rasi
├── kitty.conf
├── tmux.conf
├── nvim.lua
├── swaync.css
├── hyprland.lua
└── fcitx5/                 完整 Classic UI 皮肤及 SVG 资源
        │
        └── ~/.config/theme-current -> 上述目录
```

选择没有对应固定主题的壁纸时，Matugen 将同样的通用适配文件和 Fcitx 皮肤生成到
`~/.cache/mlyue-theme/wallpaper/`，随后原子切换同一个入口。位于预设同名目录中的
壁纸则保留对应的固定配色：

```text
wallpaper-selector.sh
├── 预设同名目录：awww img + 固定主题
└── 其他壁纸：awww img + matugen image
                      └── ~/.cache/mlyue-theme/wallpaper/
                                  │
                                  └── ~/.config/theme-current -> 该目录
```

由于 `~/.config/waybar`、`rofi`、`kitty` 等目录本身也可能是符号链接，配置中
不能通过 `../theme-current` 寻址：内核会从仓库里的真实目录继续解析 `..`。
`theme-adapters.sh` 因此为需要相对导入的应用维护同目录、绝对目标的适配链接：

```text
waybar/colors.css             -> 当前主题的 waybar.css
rofi/colors.rasi              -> 当前主题的 rofi.rasi
kitty/colors.conf             -> 当前主题的 kitty.conf
tmux/colors.conf              -> 当前主题的 tmux.conf
nvim/lua/themes/current.lua   -> 当前主题的 nvim.lua
swaync/colors.css             -> 当前主题的 swaync.css
~/.local/share/fcitx5/themes/mlyue -> 当前主题的 fcitx5/
```

- Hyprland 使用配置目录下的绝对路径读取 `theme-current`
- Waybar、Rofi、Kitty、tmux、Neovim 和 SwayNC 只读取同目录的运行时适配链接
- Fcitx 使用完整的 `mlyue` 皮肤目录；换色后通过 `fcitx5-remote -r` 重读配置和 SVG，不重启输入法
- tmux 在 TPM/Catppuccin 加载后导入适配文件，换色时仅覆盖颜色与现有布局格式，无需重启会话
- Neovim 使用 Catppuccin 的 `color_overrides.mocha`，保留 Treesitter、LSP、Telescope 等集成；lualine 使用 `auto` 跟随当前色板
- 新启动的 Neovim 自动读取当前主题，已加载新版配置的实例会在换色时通过本地 socket 热刷新；旧实例需重启一次以注册 `MLYThemeReload` 命令，也可手动执行该命令刷新
- `~/.config/current-theme` 记录固定主题名或 `wallpaper` 模式
- 登录时先恢复上次主题，再启动 SwayNC 和 Waybar
- Catppuccin Mocha 作为默认 fallback（无壁纸时）
- 预设主题仍可通过 `themes/` 目录和主题选择器使用
- GTK 使用 `catppuccin-mocha-pink-standard+default`
- Qt 使用 Kvantum，并由 `qt6ct` 选择平台主题
- KDE 的安装不会自动让 Hyprland 会话继承 Plasma 的 GTK/Qt 外观设置
- Wlogout 还未统一配色，是当前最明显的主题缺口之一

### 壁纸轮播与图库安装

`install.sh` 会调用 `scripts/install-wallpapers.sh`，下载推荐的 6 张壁纸、
`wallppuccin` 和 `walls-catppuccin-mocha` 两个完整图库，以及 rurudo 官网公开的
7 张横版插画。Catppuccin 图片位于 `~/Pictures/wallpapers/catppuccin-mocha/`，rurudo
作品位于 `~/Pictures/wallpapers/rurudo/`，后者附有 `SOURCES.md` 来源说明。单张原图已存在时
不会覆盖本地文件，图库使用浅克隆，重复运行安装脚本可通过 `git pull --ff-only` 更新。
rurudo 作品仅供本机个人壁纸使用，不应转载、公开再分发或二次加工。

壁纸根目录下的第一层目录可绑定固定主题，例如 `catppuccin-mocha/`、`gruvbox-dark/`
和 `nord-darker/`。其他位置的壁纸（包括 `rurudo/`）使用 Matugen 自动取色。

`wallpaper-rotation.timer` 每 15 分钟随机切换壁纸，避免连续选择同一张，并随用户会话
自动启动。管理命令：

```bash
# 查看状态和下次运行时间
systemctl --user status wallpaper-rotation.timer
systemctl --user list-timers wallpaper-rotation.timer

# 关闭或恢复自动轮播
systemctl --user disable --now wallpaper-rotation.timer
systemctl --user enable --now wallpaper-rotation.timer
```

## 当前待完善项

按影响排序：

1. 安装并启用 `xdg-desktop-portal-hyprland`，恢复原生 Wayland 屏幕共享。
2. 恢复 `mediaplayer.py`，或改成直接基于 `playerctl` 的媒体模块。
3. 为 Wlogout 添加 Catppuccin 用户级布局和样式。
4. 安装并启用 Hypridle；如果继续使用现有亮度规则，还需要安装 `brightnessctl`。
5. 根据这台设备的实际硬件清理 Waybar 的电池、背光和电源模式模块。
