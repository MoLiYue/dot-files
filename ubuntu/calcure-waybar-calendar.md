# Waybar 与 Calcure 日历整合

日期：2026-12-16

## 最终效果

当前环境为 Ubuntu 22.04、Hyprland 和 Waybar，日历已经从 Waybar 自带的悬停 tooltip 切换为 **Calcure 3.4**：

- 鼠标悬停在 **AKL / SHA** 时钟上不再显示弹窗。
- 点击任一时钟，在 Kitty 中打开 Calcure。
- 已删除时钟的 `format-alt`，点击时不会再切换时间和日期格式。
- 按一次 `q` 直接退出，不再显示 `Really exit?` 确认。
- Waybar 使用绝对路径启动程序，不依赖其较精简的 `PATH`。
- Calcurse 4.9.1 仍保留在 `~/.local/bin/calcurse`，但不再是 Waybar 的默认日历。

## 安装与文件结构

Calcure 安装在独立用户级虚拟环境中，没有修改系统 Python，也不需要 sudo：

| 用途 | 路径 |
| --- | --- |
| Calcure 虚拟环境 | `~/.local/share/calcure-venv/` |
| 用户启动入口 | `~/.local/bin/calcure` |
| 启动包装脚本 | `scripts/calcure-china.sh` |
| 中国节假日/调休生成器 | `scripts/calcure-china-workdays.py` |
| Waybar 时钟配置 | `waybar/modules.jsonc` |
| Calcure 用户配置 | `~/.config/calcure/config.ini` |
| 自动生成的只读日历 | `~/.config/calcure/china-workdays.ics` |

`~/.local/bin/calcure` 是指向 `~/.config/scripts/calcure-china.sh` 的软链接。包装脚本先更新中国调休 ICS，再启动虚拟环境中的 Calcure。

注意：`~/.config/calcure/config.ini` 和 ICS 数据位于仓库之外；迁移机器时需要保留用户配置，ICS 则可以重新生成。

## 中国节日与退出设置

用户配置中的关键项目为：

```ini
ask_confirmation_to_quit = No
show_holidays = Yes
holiday_country = China
ics_event_files = ~/.config/calcure/china-workdays.ics
```

上游 `holidays` 数据库提供中国法定节假日，但名称目前显示为英文。额外补充的调休和假期事件使用中文，并放在独立只读 ICS 中，不会混入普通 `events.csv` 日程。

## 调休上班日期

生成器会读取 `python-holidays` 中的调休数据，并在每次启动 Calcure 时更新 ICS。

2026 年已验证的调班日期：

- 1 月 4 日
- 2 月 14 日、2 月 28 日
- 5 月 9 日
- 9 月 20 日
- 10 月 10 日

当前最新的 `holidays 0.107` 尚未完整收录 2027 年安排，因此脚本根据[国务院办公厅官方通知](https://www.gov.cn/zhengce/content/202611/content_7085101.htm)补充了 5 个调班日：

- 1 月 31 日（周日）
- 2 月 14 日（周日）
- 5 月 8 日（周六）
- 9 月 26 日（周日）
- 10 月 9 日（周六）

同时补齐了数据库缺失的 2027 年放假日期，包括元旦 1 月 1–3 日、春节 2 月 5–13 日、劳动节 5 月 1–5 日和国庆节 10 月 1–7 日。上游数据库以后收录这些日期时，生成器会自动去重。

## 使用与维护

直接启动：

```bash
calcure
```

更新 Calcure 和节假日数据库：

```bash
~/.local/share/calcure-venv/bin/python -m pip install --upgrade calcure holidays
```

下次启动时会根据更新后的数据库自动重新生成 ICS；2027 年官方补充数据仍保留去重保护。

修改 Waybar 配置后，应重载现有进程，而不是再次启动 Waybar：

```bash
# 查找现有 Waybar PID
ps -eo pid=,args= | awk '$2 == "waybar" {print $1}'

# 重载指定 PID
kill -USR2 <PID>
```

## 验证结果

已验证：

- Calcure 能正常启动，并按一次 `q` 退出。
- 生成器输出的 ICS 能被 Calcure 正常解析。
- 2026 年 6 个、2027 年 5 个调休上班日均正确。
- 2027 年国务院公布的各段放假日期的每一天均已被上游数据或补充 ICS 覆盖。
- 包装脚本通过 `bash -n`，从软链接启动时也能正确定位生成器。
