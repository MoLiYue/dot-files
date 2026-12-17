# Ubuntu 上 Kitty 与 Yazi PDF 预览排障

> 验证日期：2026-12-16  
> 系统：Ubuntu 22.04.5 LTS（x86_64）

## 问题与结论

在 Kitty 中使用 Yazi 预览 PDF 时，页面无法正常显示。排查确认 **PDF 文件和转换工具没有问题**，原因有两个：

1. 系统原来的 Kitty `0.21.2` 太旧。Yazi `26.9.1` 使用 Kitty Unicode placeholders（KGP）显示图片，该功能从 Kitty `0.28.0` 才开始提供。
2. Yazi 运行在 tmux 中，而 tmux 的 `allow-passthrough` 当前为 `off`，会阻止图形控制序列传给 Kitty。

[Yazi 图片预览说明](https://yazi-rs.github.io/docs/image-preview/)要求 Kitty ≥ 0.28.0；[Kitty 图形协议](https://sw.kovidgoyal.net/kitty/graphics-protocol/)也标明 Unicode placeholders 添加于 0.28.0。

### 排查依据

- `ya env` 显示 `Drivers.matches: Kgp`。
- `pdftoppm --version` 可用，版本为 `22.02.0`。
- `/tmp/yazi-1001/` 中已经生成了有效的 1275×1651 JPEG 页面，说明 PDF 能成功转换为图片。
- Ubuntu 22.04 APT 源中的 Kitty 候选版本仍为 `0.21.2`，仅执行 `apt upgrade` 无法获得所需版本。

## 已完成的修复

### 1. 安装最新稳定版 Kitty

使用官方安装器安装了 Kitty `0.51.1`，没有卸载 APT 版本，也没有修改现有的 Kitty 配置和字体设置：

```bash
curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin launch=n
ln -sf ~/.local/kitty.app/bin/kitty ~/.local/kitty.app/bin/kitten ~/.local/bin/
```

安装位置：

| 内容 | 路径 |
| --- | --- |
| 新版程序目录 | `~/.local/kitty.app/` |
| 用户 PATH 链接 | `~/.local/bin/kitty`、`~/.local/bin/kitten` |
| APT 旧版（保留作回退） | `/usr/bin/kitty` |

终端中的验证结果：

```text
$ command -v kitty
/home/yilinhe/.local/bin/kitty
$ kitty --version
kitty 0.51.1 created by Kovid Goyal
```

以后重新运行官方安装命令即可更新用户目录中的 Kitty。

### 2. 修复 Hyprland 仍启动旧版的问题

安装后，终端已经解析到新版，但 Hyprland 打开的新窗口仍实际执行 `/usr/bin/kitty`。原因是交互式 shell 的 `PATH` 包含 `~/.local/bin`，而 Hyprland 的 `PATH` 不包含该目录。

已在 `hypr/hyprland.lua` 加载各配置模块之前加入以下设置，让 Hyprland 启动的应用优先使用用户安装的二进制，并避免每次 reload 重复添加路径：

```lua
-- Prefer user-installed binaries for applications spawned by Hyprland.
local user_bin = os.getenv("HOME") .. "/.local/bin"
local current_path = os.getenv("PATH") or ""
if current_path == "" then
    hl.env("PATH", user_bin)
elseif not (":" .. current_path .. ":"):find(":" .. user_bin .. ":", 1, true) then
    hl.env("PATH", user_bin .. ":" .. current_path)
end
```

随后执行：

```bash
hyprctl reload
hyprctl configerrors
```

配置检查无错误。通过 Hyprland 启动测试窗口后，确认进程实际使用：

```text
/home/yilinhe/.local/kitty.app/bin/kitty
kitty 0.51.1 created by Kovid Goyal
```

原来已经打开的旧窗口不会自动升级，需要关闭后重新打开。

## 尚待处理：tmux 图形透传

当前实测状态：

```text
allow-passthrough off
input-buffer-size 104857600
```

因此，**Kitty 升级和 Hyprland PATH 已修复，但 tmux 中的 Yazi 图片/PDF 预览仍需开启透传**。按照 Yazi 官方建议，应在 `tmux/tmux.conf` 中添加：

```tmux
set -g allow-passthrough on
set -s input-buffer-size 104857600
set -ga update-environment TERM
set -ga update-environment TERM_PROGRAM
```

应用设置后需要重开 Yazi，并按 Yazi 官方建议重启 tmux。注意：`tmux kill-server` 会关闭该用户的所有 tmux 会话，执行前应保存其中的工作，不能只为了应用此设置而直接终止现有会话。

## 最终验证步骤

1. 关闭旧 Kitty 窗口，从 Hyprland 打开新窗口。
2. 确认 `kitty --version` 为 `0.51.1` 或更新版本。
3. 开启 tmux `allow-passthrough` 并重开相关会话。
4. 在 tmux 内运行 `ya env`，确认使用 `Kgp`。
5. 在 Yazi 中分别选中普通图片和 PDF，确认两者均能显示；PDF 多页可通过 Yazi 的预览翻页操作检查后续页面。
