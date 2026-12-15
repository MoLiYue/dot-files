# Ubuntu 配置

参阅 [Hyprland 在 Ubuntu 上的部署与排障记录](hyprland-troubleshooting.md)，其中记录了桌面会话、Waybar、Kitty、tmux 和企业微信的实测结果。

## RustDesk 远程桌面

在 Ubuntu（x86_64、ARM64）上，从仓库根目录运行：

```bash
./install.sh --rustdesk
```

脚本使用 `curl` 下载对应架构的官方 `.deb`，校验 SHA-256 后通过 `sudo apt-get install` 安装，由 APT 处理依赖。已安装 RustDesk 时会直接跳过。安装完成后可从应用菜单打开 **RustDesk**。 [RustDesk 官方 Linux 安装说明](https://rustdesk.com/docs/en/client/linux/)

## 字体与图标

以下步骤已在 Ubuntu 22.04 LTS 上验证。安装脚本联网下载固定版本并校验 SHA-256，再将资源安装到当前用户目录。安装字体和图标无需 `sudo`。

| 资源 | 使用位置 |
| --- | --- |
| FiraCode Nerd Font、FiraCode Nerd Font Mono | Wofi、Kitty |
| JetBrains Mono | Rofi、Waybar、SwayNC |
| JetBrainsMono Nerd Font | Hyprlock |
| Symbols Nerd Font | Waybar、SwayNC 的符号和图标 |
| FontAwesome | Waybar 的图标后备字体 |
| Noto Sans | Hyprtoolkit |
| Papirus、Papirus-Dark | Rofi 使用 Papirus-Dark 显示应用图标，图标目录包含指向 Papirus 的链接 |

从仓库根目录运行安装和验证脚本：

```bash
./ubuntu/install-fonts-icons.sh
./ubuntu/verify-fonts-icons.sh
```

如缺少依赖，可通过 APT 安装：

```bash
sudo apt install ca-certificates curl fontconfig gtk-update-icon-cache xz-utils
```

脚本从 Nerd Fonts v3.5.1 下载补丁字体，从 Ubuntu 22.04 软件包提取 JetBrains Mono、FontAwesome、Noto Sans 和 Papirus。默认安装到 `~/.local/share/fonts/dotfiles-ubuntu/` 和 `~/.local/share/icons/`。如果设置了 `XDG_DATA_HOME`，则以该目录为准。

安装脚本会刷新 Fontconfig 缓存，并为新安装的 Papirus 主题生成图标缓存。验证脚本检查 Fontconfig 是否匹配配置指定的字体，以及用户目录中的图标主题索引是否可读。已运行的应用可以重新打开以加载这些资源。

## Neovim、LazyVim 与 Lazygit

以下安装已在 Ubuntu 22.04 LTS（x86_64）上验证。二进制文件均安装到当前用户目录，无需 `sudo`。

| 组件 | 安装方式 |
| --- | --- |
| Neovim | 将 0.12.7 官方 Linux 压缩包解压到 `~/.local/opt/nvim-v0.12.7/`，再将 `~/.local/bin/nvim` 链接到其中的 `bin/nvim`。将 `~/.local/bin` 放在 `/usr/bin` 前，终端就会使用新版。APT 安装的 0.6.1 仍位于 `/usr/bin/nvim`。 [Neovim 0.12.7](https://github.com/neovim/neovim/releases/tag/v0.12.7) |
| LazyVim | 复用仓库的 `nvim/` 子模块，配置通过 `~/.config/nvim` 加载。首次启动会下载插件，可用 `:Lazy restore` 将已安装的插件恢复到子模块中 `lazy-lock.json` 记录的版本。 [LazyVim 安装说明](https://www.lazyvim.org/installation) [锁定文件说明](https://lazy.folke.io/usage/lockfile) |
| Tree-sitter CLI | 将通过 SHA-256 校验的 conda-forge 0.26.12 二进制文件安装为 `~/.local/bin/tree-sitter`。本次安装备份了 Mason 下载的副本，避免它遮蔽兼容 Ubuntu 22.04 的版本。 [conda-forge 软件包](https://anaconda.org/conda-forge/tree-sitter-cli) |
| Lazygit | 下载 0.66.3 官方 Linux 压缩包，对照发布页提供的校验文件验证 SHA-256，再将二进制文件安装为 `~/.local/bin/lazygit`。 [Lazygit 0.66.3](https://github.com/jesseduffield/lazygit/releases/tag/v0.66.3) |

首次部署仓库配置时，按[仓库根目录的安装步骤](../README.md#安装配置)初始化子模块并创建配置链接。本次修复还备份了 `~/.local/share/nvim/lazy/` 中不完整的 `lazy.nvim` 检出，然后重新下载了锁定版本。

验证命令如下。在 Neovim 内还可运行 `:checkhealth lazy nvim-treesitter`。

```bash
command -v nvim lazygit tree-sitter
nvim --version
lazygit --version
tree-sitter --version
```

本次验证确认 LazyVim 可以启动，52 个插件均匹配锁定版本，37 个 Tree-sitter 解析器可用。Mason 的部分 Go、CMake 和 Markdown 工具仍有依赖错误，CodeLLDB 下载未完成。
