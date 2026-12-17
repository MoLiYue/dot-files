# VS Code 密钥环与工作区问题记录

## 环境

- 系统：Ubuntu 22.04.5 LTS
- 桌面：Hyprland（Wayland）
- 当时安装的 VS Code：`1.148.0-1795526052`
- 密钥环：GNOME Keyring，通过 `libsecret` 访问

## 1. 无法识别 OS 密钥环

### 问题现象

VS Code 启动时提示：

```text
An OS keyring couldn't be identified for storing the encryption related data
in your current desktop environment.
```

### 检查结果

系统已经安装 GNOME Keyring 和 `libsecret`，密钥环守护进程正在运行，默认的 `login` collection 也已解锁。问题不是缺少密钥环，而是 Hyprland 环境下 VS Code 未能自动选择正确的加密后端。

不要选择 **Use weaker encryption**，否则不会使用 OS 密钥环保护相关数据。

### 解决方案

在 `~/.vscode/argv.json` 中明确指定：

```jsonc
{
    // 保留文件中的其他已有配置。
    "password-store": "gnome-libsecret"
}
```

修改后必须完全退出所有 VS Code 窗口，再重新启动；仅执行 **Reload Window** 不足以重新初始化加密后端。

## 2. VS Code 仍打开在工作区 1

### 原因

原窗口规则只匹配 `code`、`Code` 和 `code-url-handler`，但当前版本 VS Code 在 Hyprland 中实际报告的窗口类和初始窗口类都是：

```text
com.microsoft.VSCode
```

因此，原规则没有匹配到 VS Code 窗口。

### 解决方案

在 `hypr/conf/windowrules/windowrule.lua` 中将新类名加入工作区 4 的规则：

```lua
hl.window_rule({
    match = { class = "^(code|Code|code-url-handler|com[.]microsoft[.]VSCode)$" },
    workspace = "4",
})
```

应用配置：

```bash
hyprctl reload
hyprctl configerrors
```

窗口规则主要作用于新打开的窗口；已经打开的 VS Code 窗口需要单独移动。本次已通过 Hyprland Lua API 将其移到工作区 4，并通过 `hyprctl clients -j` 确认结果。

最终状态：Hyprland 没有配置错误，当前 VS Code 位于工作区 4，新窗口也会自动匹配该规则。

## 3. VS Code 版本

截至 2026-12-15：

| 项目 | 版本 |
| --- | --- |
| 本机已安装 | `1.148.0` |
| Microsoft 官方最新稳定版 | `1.150.0` |
| APT 仓库候选版本 | `1.150.0-1796795979` |

因此，当时安装的版本不是最新稳定版。可通过以下命令升级：

```bash
sudo apt update
sudo apt install --only-upgrade code
```

升级后完全退出并重新启动 VS Code。上述密钥环和工作区配置不受升级影响。
