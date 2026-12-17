# Kitty 字体迁移与中文方框排障记录

日期：2026-12-16

## 最终目标

- Kitty 主字体使用 **Maple Mono NF CN**，负责英文、编程连字和 Nerd 图标。
- 中文表意文字、中文标点和全角字符使用 **LXGW WenKai Mono（霞鹜文楷等宽）**。
- 不再使用 **Sarasa Term SC Nerd**。
- 保留原有的 `font_size 12.0`。
- 字体安装、校验和使用说明同步纳入 Ubuntu 安装脚本。

## 最终配置

`kitty/kitty.conf` 中的关键配置为：

```conf
font_family      Maple Mono NF CN
bold_font        auto
italic_font      auto
bold_italic_font auto

font_size 12.0

# Use LXGW WenKai Mono for CJK ideographs, punctuation, and full-width forms.
symbol_map U+2E80-U+303F,U+3200-U+33FF,U+3400-U+4DBF,U+4E00-U+9FFF,U+F900-U+FAFF,U+FE30-U+FE4F,U+FF00-U+FFEF,U+20000-U+2FA1F,U+30000-U+323AF LXGW WenKai Mono
```

字体分工：

| 字符类型 | 字体 |
| --- | --- |
| 英文、数字、编程连字 | Maple Mono NF CN |
| Nerd 图标 | Maple Mono NF CN |
| 中文、中文标点、全角字符 | LXGW WenKai Mono |

## 已安装字体

### Maple Mono NF CN

- 来源：[`subframe7536/maple-font`](https://github.com/subframe7536/maple-font)
- 版本：`v7.9`
- 发布包：`MapleMono-NF-CN.zip`
- SHA-256：`af913b6322905348b3f50e4397fedc35b3a880db5effcce7969003051dcd3e94`
- 安装目录：`~/.local/share/fonts/dotfiles-ubuntu/MapleMonoNFCN/`
- 安装内容：完整字重、斜体和许可证。

### LXGW WenKai Mono

- 来源：[`lxgw/LxgwWenKai`](https://github.com/lxgw/LxgwWenKai)
- 版本：`v1.530`
- 发布包：`lxgw-wenkai-v1.530.zip`
- SHA-256：`1644a3f88f84b9627c1b00e3e41c5752ef1bdea0dec2ac3a024bf107a7bd149e`
- 安装目录：`~/.local/share/fonts/dotfiles-ubuntu/LXGWWenKaiMono/`
- 安装内容：Light、Regular、Medium 三种等宽字重及 OFL 许可证。

Sarasa 已从 Kitty 配置、安装脚本和验证清单中移除。此前安装的 Sarasa 文件仍保留在系统中，但当前配置不会再使用它。FiraCode 字体也仍然保留，供 Wofi 使用。

## 仓库改动

| 文件 | 改动 |
| --- | --- |
| `kitty/kitty.conf` | Maple 作为主字体，WenKai 作为 CJK `symbol_map` |
| `ubuntu/install-fonts-icons.sh` | 固定版本下载、SHA-256 校验及用户级安装 Maple 和 WenKai |
| `ubuntu/verify-fonts-icons.sh` | 增加 Maple 和 WenKai 的 Fontconfig 验证 |
| `ubuntu/SHA256SUMS` | 固定两个字体发布包的校验值 |
| `ubuntu/README.md` | 更新字体用途、依赖和版本说明 |

所有字体均安装到用户目录，无需 `sudo`。安装脚本可重复执行，资源已安装时会正常跳过。

注意：Kitty 配置位于独立子模块中。本次相关修改以及其他已有用户修改均未提交。

## 验证结果

已完成以下验证：

- `bash -n ubuntu/install-fonts-icons.sh ubuntu/verify-fonts-icons.sh` 通过。
- `./ubuntu/install-fonts-icons.sh` 执行成功，重复执行可正常跳过。
- `./ubuntu/verify-fonts-icons.sh` 能识别 Maple、WenKai 以及其他所需字体和图标主题。
- `fc-match` 和 `kitty list-fonts` 均能识别 Maple 与 WenKai。
- Kitty 配置解析结果符合预期：主字体为 Maple，`U+4E2D` 映射到 WenKai，Nerd 图标不被 `symbol_map` 覆盖。
- FreeType 能找到 `中`、`文`、`测`、`试`、`，`、`。` 的有效 WenKai 字形，字体文件本身没有缺字。
- 使用当前完整配置进行 Kitty 渲染测试时，中文能由 WenKai 字形处理。
- 主仓库和 Kitty 子模块的 `git diff --check` 通过。

日常复查可运行：

```bash
./ubuntu/verify-fonts-icons.sh
fc-match 'Maple Mono NF CN'
fc-match 'LXGW WenKai Mono'
```

## 中文全部变成方框的原因

问题不是 OpenCode 缺少字体设置，也不是 WenKai 缺少中文字形，而是运行中的 **Kitty 0.21.2** 缓存了旧字体列表。

Kitty 的 `fonts/fontconfig.py` 使用 `lru_cache` 缓存 `all_fonts_map()`。`Ctrl+Shift+F5` 或 `SIGUSR1` 虽然会重新读取 `kitty.conf` 并应用字体配置，却不会清除这个字体列表缓存。

因此，在 Kitty 已运行时才安装 WenKai，会出现以下情况：

1. 配置重载后要求使用新的 WenKai 字体族。
2. 当前 Kitty 进程仍只掌握启动时的字体列表。
3. WenKai 解析失败后回退到其他字体。
4. 中文最终显示为缺字方框。

## 解决办法

**完全关闭并重新启动旧的 Kitty 进程，仅重载配置不够。**

操作前保存未写入的工作；如果使用 tmux，可先分离会话，再在新 Kitty 中重新连接：

```bash
tmux detach
```

新进程启动时已经确认加载：

```text
normal face: .../MapleMonoNFCN/MapleMono-NF-CN-Regular.ttf
Symbol map faces:
.../LXGWWenKaiMono/LXGWWenKaiMono-Regular.ttf
```

可使用以下文本检查实际显示：

```bash
printf '中文测试，。\n'
```

排障时已另外打开一个新的 Kitty 进程，以免强制关闭现有终端会话。旧窗口仍需在方便时手动重启。

## OpenCode 与字体的关系

OpenCode TUI 不负责选择字体，也没有独立的字体配置项。它只输出 Unicode 字符，最终由终端渲染：

```text
OpenCode TUI → tmux → Kitty → Maple / WenKai
```

tmux 不改变字体选择。因此，只要 Kitty 的新进程正确加载上述字体，OpenCode 中的中文也会使用同一套配置。

OpenCode Desktop 和网页版不读取 Kitty 配置，需要分别在其应用或系统字体环境中处理。
