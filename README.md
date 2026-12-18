# Readme

## 安装配置

以下命令适用于已有 Hyprland 桌面的普通用户。先在仓库根目录运行 `git submodule update --init --recursive`，再选择一种安装方式。

| 环境 | 命令 | 安装内容 |
| --- | --- | --- |
| Arch Linux | `./install.sh --arch` | 用 pacman 安装桌面、终端和字体依赖，再部署日历和通用配置。 |
| [Ubuntu 22.04 及以上](ubuntu/README.md) | `./install.sh --ubuntu` | 用 APT 补齐基础工具，在用户目录安装并校验字体和图标，再部署日历和通用配置。 |
| 已备好依赖的两种系统 | `./install.sh` | 只执行通用部署，包括配置链接、主题、tmux 插件、壁纸下载和每 15 分钟轮播。 |

系统参数会核对 `/etc/os-release`。通过 SSH 安装时使用交互式终端（如 `ssh -t`），在终端内完成 sudo 验证。无终端时脚本会打印缺失软件包的安装命令，跳过依赖不足的步骤。补齐依赖后重新运行对应命令。

点击 Waybar 的任一时钟可打开 Calcure。两种系统都使用独立的 Python 虚拟环境。首次创建配置时启用中国节假日和调休日历。已有配置会保留，可在 `~/.config/calcure/config.ini` 的 `[Parameters]` 中将 `~/.config/calcure/china-workdays.ics` 加入 `ics_event_files`。

### Arch Linux 专用选项

Maple Mono NF CN 和霞鹜文楷等宽使用 archlinuxcn 软件源。GTK 应用按需安装 `fcitx5-gtk`。翻译工具可通过 `yay -S pot-translation-bin manggo` 安装。启动 Pot 后选中文字，按 `Super + Alt + T` 划词翻译。按 `Super + Alt + M` 打开 Manggo 输入窗口。

## 统一主题与壁纸轮播

[统一主题、壁纸与应用配色](docs/theme-and-wallpaper.md) 记录完整使用和维护说明，包括：

- 固定预设与 Matugen 壁纸取色的匹配规则。
- Hyprland、Waybar、Rofi、Kitty、SwayNC、tmux、Neovim、lualine 和 Fcitx 5 联动。
- 每 15 分钟随机轮播、systemd 管理和壁纸库安装。
- 主题适配文件、运行中热刷新及常见故障排查。

## RustDesk 远程桌面

Arch Linux（x86_64）和 Ubuntu（x86_64、ARM64）都可以在仓库根目录运行：

```bash
./install.sh --rustdesk
```

脚本需要联网和 `curl`，会下载并校验官方安装包，然后用 `sudo` 调用系统包管理器安装。Arch Linux 使用 `pacman -U`，Ubuntu 使用 APT。已安装 RustDesk 时会直接跳过。安装完成后在应用菜单搜索 **RustDesk** 即可打开。 [RustDesk 官方发布页](https://github.com/rustdesk/rustdesk/releases/tag/1.5.4)

## tmux

先安装 `tmux`，再运行 `./install.sh`。脚本会安装 TPM（tmux 插件管理器），并下载配置中声明的插件，包括 Catppuccin 主题。下载需要联网。下次启动 tmux 服务时，TPM 会自动加载已安装的插件。

如果 tmux 已经在运行，在会话内执行以下命令重新加载配置：

```bash
tmux source-file "${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf"
```

手动安装或新增插件时，在 tmux 内先按 **Ctrl+A**，松开后再按 **Shift+I**（大写 `I`）。如果自动安装失败，可以在恢复网络后重新运行 `./install.sh`。

## Arch Linux 下的 Hyprland

### 音频栈（WiVRn / VRChat）

Hyprland 桌面的音频栈已从旧的混合方案迁移到完整的 PipeWire
方案，便于 WiVRn 动态创建和路由虚拟扬声器、麦克风。

软件变动：

| 原软件 | 现软件 | 说明 |
| --- | --- | --- |
| `pipewire-media-session` | `wireplumber` | 使用 WirePlumber 管理 PipeWire 设备、策略和路由 |
| `pulseaudio` | `pipewire-pulse` | 由 PipeWire 提供 PulseAudio 兼容接口，供 Steam、Wine/Proton、VRChat 等软件使用 |
| `pulseaudio-bluetooth` | `pipewire-audio` + `wireplumber` | 蓝牙音频改由 PipeWire 音频栈管理，不需要额外安装 `pipewire-bluetooth` |

最终使用的软件包：

```text
pipewire
pipewire-audio
pipewire-pulse
wireplumber
```

迁移命令：

```bash
sudo pacman -Rns pulseaudio-bluetooth
sudo pacman -S pipewire pipewire-audio pipewire-pulse wireplumber
systemctl --user restart pipewire pipewire-pulse wireplumber
```

安装过程中如果提示以下冲突，确认移除旧软件即可：

```text
wireplumber <-> pipewire-media-session
pipewire-pulse <-> pulseaudio
```

检查服务和音频路由：

```bash
systemctl --user --no-pager status pipewire pipewire-pulse wireplumber
wpctl status
```

WiVRn 只会在头显连接后创建虚拟音频节点。连接 Quest 后，`wpctl
status` 中应出现 `WiVRn` 扬声器和 `WiVRn (microphone)` 麦克风。可将
WiVRn 扬声器设为默认输出：

```bash
wpctl set-default <WiVRn-sink-id>
```

已有的 VRChat 音频流不一定会自动迁移到新的默认输出；可以重启
VRChat，或安装 `pavucontrol` 后在 Playback 页面手动切换：

```bash
sudo pacman -S pavucontrol
```

## feh

```bash
xdg-mime default feh.desktop image/jpeg
xdg-mime default feh.desktop image/png
xdg-mime default feh.desktop image/jpg
```

add `--fullscreen --borderless --zoom fill --auto-zoom --scale-down --hide-pointer`
to feh.desktop

## Zsh

首次启动 Zsh 时会自动下载 Zinit 和插件。Arch 安装流程会安装 Starship，tmuxifier 由 TPM 安装。

## Arch Linux 下的 fastfetch

### chafa

```bash
yay -S chafa
```
