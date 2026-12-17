# Readme

## 安装配置

首次安装时，先安装 `git`，然后在仓库根目录运行以下命令：

```bash
git submodule update --init --recursive
./install.sh
```

第一条命令会检出所有子模块，包括 Kitty 配置中的 Catppuccin 主题。已有的配置如果缺少 Kitty 主题，在仓库根目录重新运行这条命令，再打开新的 Kitty 窗口即可。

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

## Hyprland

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

[zi](https://wiki.zshell.dev/docs/getting_started/installation)

```bash
sh -c "$(curl -fsSL get.zshell.dev)" -- -i skip -b main
```

[starship](https://starship.rs/guide/)

```bash
curl -sS https://starship.rs/install.sh | sh
```

## fastfetch

### chafa

```bash
yay -S chafa
```
