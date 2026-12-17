# Ubuntu 上修复 Yazi 的 Zoxide 集成

日期：2026-12-15

## 问题原因

环境为 Ubuntu 22.04（Jammy）和 Yazi `26.9.1`。Yazi 来自官方仓库，但 Zoxide 和 fzf 来自 Ubuntu 软件源，版本过旧：

| 软件 | Ubuntu 原版本 | 问题 |
| --- | --- | --- |
| Zoxide | `0.4.3` | 不支持 Yazi 使用的 `zoxide query … --exclude …` 参数 |
| fzf | `0.29` | 不支持 Yazi 传入的 `--scrollbar` 等新参数 |

因此，即使 Zoxide 数据库已有目录记录，Yazi 仍可能错误提示 `No directory history found`。

## 处理结果

已从官方 GitHub Release 下载并校验 SHA-256，将以下用户级二进制安装到 `~/.local/bin`：

```text
~/.local/bin/zoxide  → 0.11.0
~/.local/bin/fzf     → 0.76.0
```

`~/.local/bin` 在 `PATH` 中优先于 `/usr/bin`，所以新版本会覆盖 Ubuntu 软件源的命令查找结果。没有修改 apt 软件包，也没有修改 dotfiles 配置。

## 数据库迁移与备份

Zoxide `0.11.0` 已将数据库从 `db.zo` 自动迁移为纯文本 `db.txt`：

```text
~/.local/share/zoxide/db.txt
```

原数据库备份位于：

```text
~/.local/share/zoxide/db.zo.pre-0.11.0-20261215-183221.bak
```

## 验证与使用

已确认：

- 原先失败的 `zoxide query -l --exclude …` 正常执行。
- Yazi 使用的 Zoxide/fzf 参数和目录选择流程正常。
- Zsh 中的 `j`、`ji` 函数正常，Zoxide doctor 检查通过。

重新打开终端，或执行：

```bash
exec zsh
```

重启 Yazi 后，按 **Shift+Z** 使用 Zoxide；小写 **z** 使用 fzf。Shell 中继续使用 `j` 和 `ji`，因为 `zshrc/.zshrc` 配置了 `zoxide init zsh --cmd j`。
