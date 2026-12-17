# 统一主题、壁纸与应用配色

本文档记录固定主题、Matugen 壁纸取色、15 分钟随机轮播，以及 tmux、Neovim、lualine 和 Fcitx 5 的联动方式。

## 功能总览

统一主题为八类组件提供配置。lualine 复用 Neovim 色板；Fcitx 使用包含颜色配置和 SVG 资源的完整皮肤目录。

| 组件 | 联动内容 | 生效方式 |
| --- | --- | --- |
| Hyprland | 活动／非活动窗口边框 | `hyprctl` 立即更新 |
| Waybar | 背景、文字、工作区、模块和强调色 | 发送 `SIGUSR2`，立即重新加载 CSS |
| Rofi | 应用启动器、主题选择器和壁纸选择器配色 | 下次打开时生效 |
| Kitty | 背景、前景、光标、选区、标签栏、边框和 ANSI 16 色 | 发送 `SIGUSR1`，立即重新加载 |
| SwayNC | 通知弹窗、通知中心、文字、按钮和强调色 | `--reload-css` 立即生效 |
| tmux | 状态栏、窗口列表、窗格边框、消息和复制模式 | 重新加载颜色文件，无需重启会话 |
| Neovim + lualine | Catppuccin 高亮体系、插件集成和状态栏 | 新实例自动读取；支持已打开实例热刷新 |
| Fcitx 5 | 候选词、预编辑、菜单、圆角背景、图标和托盘文字颜色 | `fcitx5-remote -r` 热刷新，无需重启输入法 |

Matugen 模板和固定预设都输出七个通用适配文件和一个完整 Fcitx 皮肤目录：

```text
waybar.css
rofi.rasi
kitty.conf
tmux.conf
nvim.lua
swaync.css
hyprland.lua
fcitx5/
├── theme.conf
├── panel.svg
├── highlight.svg
├── prev.svg
├── next.svg
├── arrow.svg
├── radio.svg
└── tray.conf
```

活动主题缺少其中任何一个非空文件时，都会被视为不完整，而不是静默使用半套配色。

## 主题目录与状态

```text
~/.config/theme-current/       当前生效的主题目录（符号链接）
~/.config/current-theme        固定预设名称，或 wallpaper
~/.config/current-wallpaper    当前壁纸的完整路径

~/.cache/mlyue-theme/wallpaper/         Matugen 壁纸取色输出
~/.cache/mlyue-theme/presets/<name>/    由 colors.sh 生成的固定预设输出
```

目前提供三个固定预设：

- `catppuccin-mocha`：使用 `themes/catppuccin-mocha/apps/` 中的静态配置。
- `gruvbox-dark`：由 `themes/gruvbox-dark/colors.sh` 生成。
- `nord-darker`：由 `themes/nord-darker/colors.sh` 生成。

## 壁纸与主题的匹配规则

壁纸根目录默认为：

```text
~/Pictures/wallpapers/
```

脚本使用图片相对路径的**第一层目录名**匹配 `themes/*/colors.sh`：

```text
~/Pictures/wallpapers/catppuccin-mocha/example.webp
                       └── 匹配 themes/catppuccin-mocha/colors.sh

~/Pictures/wallpapers/rurudo/example.webp
                       └── rurudo 不是预设，使用 Matugen
```

具体行为：

1. 匹配到固定预设时，应用该预设的完整配色。
2. 同一个预设目录内继续轮播时，只更换图片，不重新取色或刷新主题。
3. 未匹配到预设的图片使用 Matugen 取色，包括 `rurudo/` 和直接位于壁纸根目录的图片。
4. 随机轮播在有其他候选图片时，会排除上一张，避免连续重复。
5. 壁纸选择器显示相对路径，因此不同图库中的同名文件也能区分。

## 日常使用

### 图形入口

| 操作 | 快捷键／脚本 |
| --- | --- |
| 选择固定主题 | `Super + Shift + T` |
| 选择壁纸或随机切换 | `Super + Shift + W` |
| 主题选择器 | `scripts/theme-selector.sh` |
| 壁纸选择器 | `scripts/wallpaper-selector.sh` |

### 命令行

```bash
# 切换固定主题
~/.config/scripts/apply-theme.sh catppuccin-mocha
~/.config/scripts/apply-theme.sh gruvbox-dark
~/.config/scripts/apply-theme.sh nord-darker

# 切换固定主题，但不修改当前壁纸
~/.config/scripts/apply-theme.sh --no-wallpaper catppuccin-mocha

# 使用指定壁纸，并按目录规则选择固定预设或 Matugen
~/.config/scripts/wallpaper.sh /完整路径/图片.webp

# 随机切换，不发送桌面通知
~/.config/scripts/wallpaper.sh --quiet random

# 等价于直接指定壁纸的 apply-theme 入口
~/.config/scripts/apply-theme.sh --wallpaper /完整路径/图片.webp
```

`wallpaper.sh --set-only` 只设置壁纸，不改变配色；`--restore` 用于会话恢复，一般不需要日常手动执行。

## 每 15 分钟随机轮播

轮播由 systemd user service/timer 管理：

```text
systemd/user/wallpaper-rotation.service
systemd/user/wallpaper-rotation.timer
```

服务实际执行：

```bash
~/.config/scripts/wallpaper.sh --quiet random
```

安装脚本会链接并启用定时器。常用管理命令：

```bash
# 查看状态、下次触发时间和服务日志
systemctl --user status wallpaper-rotation.timer
systemctl --user list-timers wallpaper-rotation.timer
systemctl --user status wallpaper-rotation.service
journalctl --user-unit=wallpaper-rotation.service -n 100 --no-pager

# 停止并禁用自动轮播
systemctl --user disable --now wallpaper-rotation.timer

# 恢复自动轮播
systemctl --user enable --now wallpaper-rotation.timer

# 手动触发一次，不改变定时周期
systemctl --user start wallpaper-rotation.service
```

服务环境包含 Nix 和 `~/.local/bin`，因此定时器环境中的 `matugen`、`awww`、`hyprctl`、`tmux`、`nvim` 和 `fcitx5-remote` 不依赖交互式 Shell 的 PATH。

登录时由 `scripts/desktop-ui.sh` 恢复上次状态，再启动 SwayNC 和 Waybar。恢复失败时回退到 Catppuccin Mocha。

## 壁纸库安装

运行根目录的 `./install.sh` 会：

1. 创建预设对应的壁纸目录。
2. 链接 `systemd/user/` 中的 service 和 timer。
3. 链接当前主题，包括 Fcitx 的 `mlyue` 皮肤，并保留其他输入设置。
4. 调用 `scripts/install-wallpapers.sh` 安装壁纸。
5. 启用 `wallpaper-rotation.timer`。

壁纸安装脚本包含：

- `catppuccin-mocha/` 下此前选定的 6 张单图。
- `wallppuccin` 完整图库。
- `walls-catppuccin-mocha` 完整图库。
- `rurudo/` 下 7 张官网公开横版作品原图。

重复安装时，已有单图不会覆盖；图库使用浅克隆，并通过 `git pull --ff-only` 更新。下载或更新图库期间会暂停轮播，结束后恢复。单个下载失败会保留错误并允许重新运行脚本重试。

rurudo 图片不裁剪、不加工，来源与作品页记录于：

```text
~/Pictures/wallpapers/rurudo/SOURCES.md
```

这些作品仅用于本机个人壁纸，不应转载、公开再分发或二次加工。

## 配置适配机制

活动主题通过以下绝对目标适配链接供各程序读取：

```text
~/.config/waybar/colors.css           -> 当前主题的 waybar.css
~/.config/rofi/colors.rasi            -> 当前主题的 rofi.rasi
~/.config/kitty/colors.conf           -> 当前主题的 kitty.conf
~/.config/tmux/colors.conf            -> 当前主题的 tmux.conf
~/.config/nvim/lua/themes/current.lua -> 当前主题的 nvim.lua
~/.config/swaync/colors.css           -> 当前主题的 swaync.css
~/.local/share/fcitx5/themes/mlyue    -> 当前主题的 fcitx5/
```

这些链接由 `scripts/theme-adapters.sh` 维护，是运行时文件，不应提交。Fcitx 链接包含完整目录，因此皮肤里的相对 SVG 引用始终在同步后的主题内部解析。

不要在 Waybar、Rofi、Kitty、tmux 或 Neovim 的配置中使用 `../theme-current` 相对寻址。`~/.config/<app>` 本身可能链接到仓库，内核会先解析该链接，再从仓库中的实际目录处理 `..`，最终访问错误位置。Hyprland 使用配置目录拼出的绝对路径读取 `theme-current/hyprland.lua`，不受这一限制。

## tmux 联动

`tmux/tmux.conf` 的加载顺序是：

1. TPM 加载插件。
2. `catppuccin/tmux` 建立原有状态栏布局。
3. `source-file -q '~/.config/tmux/colors.conf'` 覆盖配色和对应格式。

当前 Catppuccin tmux 插件不支持完整自定义色板，因此颜色文件会覆盖状态栏、普通／当前窗口、窗格边框、消息、复制模式和 display-panes 等选项，避免部分区域残留旧 Mocha 颜色。现有模块布局、窗口文本和 prefix 状态切换逻辑会保留。

`reload-terminal-themes.sh` 使用 `tmux -N` 检查并重载当前／默认 server，不会为了换色创建新 server，也不需要结束现有会话。独立命名的 `tmux -L` 或 `tmux -S` server 不属于默认 server 的自动刷新范围。

## Neovim 与 lualine 联动

Neovim 仍使用 `catppuccin/nvim`，不会改成不完整的手写 colorscheme：

- `matugen/templates/nvim-colors.lua` 和固定预设生成完整的 26 色 Catppuccin 色板。
- `nvim/lua/config/theme.lua` 将色板写入 `color_overrides.mocha`。
- Treesitter、LSP、Telescope、GitSigns 等现有 Catppuccin 集成继续共用同一色板。
- 热刷新时重新编译 Catppuccin 高亮并重新应用 `catppuccin-mocha`。
- lualine 使用 `theme = "auto"`，通过 Catppuccin 自带主题和 `ColorScheme` 事件跟随新色板。

lualine 不再加载旧的硬编码 `themes.catppuccin_lualine` 表，因此模式段外观可能与旧自定义样式略有区别，但不会再固定为 Mocha。

主题脚本通过 Neovim 默认本地 socket 执行 `MLYThemeReload`，不会打开缓冲区、附加 UI 或注入按键。实例使用自定义 `--listen` 地址且不符合默认 socket 命名规则时，可能无法被自动发现。

**在接入此功能前已经打开的旧 Neovim 实例需要重启一次**，以加载新版配置并注册命令。之后主题轮播无需再重启，也可以在 Neovim 内手动刷新：

```vim
:MLYThemeReload
```

可检查命令是否已注册：

```vim
:echo exists(':MLYThemeReload')
```

返回 `2` 表示命令可用；`0` 通常表示这是尚未加载新版配置的旧实例。

## Fcitx 5 联动

Fcitx 5 的 Classic UI 使用统一皮肤名 `mlyue`。活动主题中的 `fcitx5/` 包含：

- `theme.conf`：普通候选词、预编辑、选中候选词、菜单和翻页按钮的颜色与布局。
- `panel.svg`、`highlight.svg`：随色板生成的圆角背景和候选词高亮，不会残留旧 Mauve 色块。
- `prev.svg`、`next.svg`、`arrow.svg`、`radio.svg`：翻页、子菜单和菜单标记图标。
- `tray.conf`：供适配脚本写入 Classic UI 的托盘文字与描边颜色，不由 Fcitx 直接加载。

`theme-adapters.sh` 仅在 `~/.config/fcitx5/conf/classicui.conf` 中维护以下设置：

```text
Theme=mlyue
TrayTextColor=<当前前景色>
TrayOutlineColor=<当前深色背景色>
```

如果配置已有 `ThemeDark`，也会将其设为 `mlyue`；不会擅自启用自动深色模式。字体、字号、每页候选词数量、输入法、快捷键和其他现有设置均保留。原来的 `catppuccin-mocha-mauve` 皮肤目录不会被删除，仍可手动选回。

换色完成后，`wallpaper.sh`、`apply-theme.sh` 和根目录安装脚本会通过 DBus 执行：

```bash
fcitx5-remote -r
```

这会重新读取 Classic UI 配置和同名皮肤，**不会执行 `fcitx5 -r --replace`，也不会重启 Fcitx 进程**。手动编辑当前皮肤后可使用同一命令刷新。

## Matugen 配置约定

`matugen/config.toml` 中保留：

```toml
[config]
reload_apps = false
set_wallpaper = false
```

壁纸设置和程序重载都由主题脚本统一负责，避免 Matugen 与脚本重复操作。模板位于 `matugen/templates/`，新增模板后应同时：

1. 在 `matugen/config.toml` 注册输入和输出路径。
2. 将输出加入三个主题完整性检查：`wallpaper.sh`、`apply-theme.sh` 和 `theme-adapters.sh`。
3. 为无 `apps/` 的固定预设补上生成逻辑；Fcitx 等包含多份资源的应用可以拆成独立渲染函数。
4. 为带静态 `apps/` 的预设补齐对应文件。
5. 如果需要同目录适配链接，在 `theme-adapters.sh` 中增加链接，并将仓库内的运行时文件加入相应 `.gitignore`。
6. 在 `reload_apps()` 或 `reload-terminal-themes.sh` 中补充必要的运行中刷新行为。

## 当前未联动范围

以下软件不会因为 Matugen 壁纸取色而自动完整换主题：

- 浏览器主题。
- 通用 GTK／Qt 应用主题。
- Wlogout。

GTK 和 Qt 仍有各自的静态设置；它们不应被误认为已接入壁纸取色。终端内使用 ANSI 色的程序可能随 Kitty 色板间接变化，但 Neovim 和 tmux 已使用上面的专用联动机制。

## 故障排查

### 查看实际状态

```bash
cat ~/.config/current-theme
cat ~/.config/current-wallpaper
readlink -f ~/.config/theme-current
readlink ~/.config/waybar/colors.css
readlink ~/.config/tmux/colors.conf
readlink ~/.config/nvim/lua/themes/current.lua
readlink ~/.local/share/fcitx5/themes/mlyue
grep -E '^(Theme|TrayTextColor|TrayOutlineColor)=' ~/.config/fcitx5/conf/classicui.conf
```

`current-theme` 为 `wallpaper` 时，通用适配目标与 Fcitx 皮肤应位于 `~/.cache/mlyue-theme/wallpaper/`；为固定预设名称时，应指向该预设的静态或生成目录。

### Waybar 没有换色

Nix 包装后的实际进程名可能是 `.waybar-wrapped`，而不是 `waybar`。现有 `wallpaper.sh` 和 `apply-theme.sh` 已同时向两种进程名发送 `SIGUSR2`，不要只执行：

```bash
killall -SIGUSR2 waybar
```

它可能对 Nix 包装进程无效。可检查：

```bash
pgrep -af 'waybar|\.waybar-wrapped'
killall -SIGUSR2 .waybar-wrapped
```

### Kitty 没有换色

Kitty 应加载：

```text
include colors.conf
```

不再依赖旧的 `matugen-colors.conf`。适配链接应指向当前主题中的 `kitty.conf`。

### Neovim 没有自动换色

先确认 `:echo exists(':MLYThemeReload')` 返回 `2`。旧实例返回 `0` 时，重启 Neovim 一次。新实例仍无变化时，检查 `v:servername`、`~/.config/nvim/lua/themes/current.lua` 的链接目标，以及：

```bash
~/.config/scripts/reload-terminal-themes.sh
```

### Fcitx 候选词没有换色

先检查皮肤链接与 Classic UI 设置：

```bash
readlink -f ~/.local/share/fcitx5/themes/mlyue
grep -E '^(Theme|TrayTextColor|TrayOutlineColor)=' ~/.config/fcitx5/conf/classicui.conf
fcitx5-remote -r
```

`Theme` 应为 `mlyue`，皮肤目录中的八个文件都应存在且非空。仅调用 `fcitx5 --version` 可能显示 APT 版本；要确认实际运行版本，应结合进程路径检查，例如：

```bash
pgrep -af fcitx5
readlink -f "/proc/$(pgrep -o -x fcitx5)/exe"
```

Nix 包装进程的进程名可能不同，优先使用 `pgrep -af fcitx5` 输出中的 PID。不要用 `fcitx5 -r --replace` 做每 15 分钟的常规换色，因为它会替换输入法进程。

### 壁纸服务看起来没有取色

服务退出码为 0 只能说明流程执行完成，还应分别检查生成文件、适配链接和运行中程序：

```bash
journalctl --user-unit=wallpaper-rotation.service -n 100 --no-pager
ls -l ~/.cache/mlyue-theme/wallpaper/
systemctl --user is-active wallpaper-rotation.timer
```

如果当前图片来自 `catppuccin-mocha/` 等预设同名目录，沿用固定主题且不重新取色是预期行为。

## 主要文件索引

| 文件 | 用途 |
| --- | --- |
| `scripts/wallpaper.sh` | 壁纸选择、随机轮播、固定目录识别、Matugen 执行 |
| `scripts/apply-theme.sh` | 固定预设应用、无静态 `apps/` 的完整配色及 Fcitx 皮肤生成 |
| `scripts/theme-adapters.sh` | 当前主题完整性检查、适配链接和 Fcitx 皮肤／托盘设置维护 |
| `scripts/reload-terminal-themes.sh` | tmux 与 Neovim 运行中热刷新 |
| `scripts/wallpaper-selector.sh` | Rofi 壁纸选择器 |
| `scripts/theme-selector.sh` | Rofi 固定主题选择器 |
| `scripts/install-wallpapers.sh` | 单图、完整图库和 rurudo 作品的幂等安装 |
| `scripts/desktop-ui.sh` | 登录时恢复主题和壁纸，再启动桌面 UI |
| `matugen/config.toml` | 通用 Matugen 模板及 Fcitx 主题／SVG／托盘输出路径 |
| `matugen/templates/fcitx5-*` | Matugen 的 Fcitx 皮肤与矢量资源模板 |
| `themes/catppuccin-mocha/apps/fcitx5/` | Catppuccin 的静态 Fcitx 完整皮肤 |
| `nvim/lua/config/theme.lua` | Catppuccin 色板覆盖、重新编译和 `MLYThemeReload` |
| `nvim/lua/plugins/lualine.lua` | lualine 自动主题设置 |
| `tmux/tmux.conf` | TPM 后加载颜色适配文件 |
| `systemd/user/` | 随机轮播 service 和 timer |
| `install.sh` | 配置链接、壁纸安装和定时器启用入口 |
