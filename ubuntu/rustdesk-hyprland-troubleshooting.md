# RustDesk 直连与 Hyprland 屏幕共享排障记录

日期：2026-12-14  
环境：Ubuntu 22.04、Hyprland（Nix）、RustDesk 1.5.3

## 目标与当前状态

- Windows `10.8.24.90` 作为控制端，Linux `CNBESLPD210022`（`10.8.26.5`）作为被控端。
- SSH 和 RustDesk 直连此前均已成功，RustDesk 日志也记录过 Windows 在 `17:53:55` 发起的 direct access。
- 目前有两个需要分开处理的问题：
  1. **当前网络回归**：Windows 的临时有线 `/32` 路由已被删除，但 WireGuard 的 `10.8.16.0/20` 仍存在，因此 Windows 再次无法连接。应先修复路由。
  2. **屏幕共享**：切换到匹配的新 PipeWire/WirePlumber 栈后，尚未完成 Windows 重连验证，不能视为已经解决。

## 网络与 RustDesk 直连

### 路由问题与当前故障

最初发往 Windows 的回复经过 WireGuard `yilin_he`，源地址为 `10.20.0.68`，ping 和 SSH 均超时；绑定有线网卡 `eno1` 后可以 ping 通。曾添加以下运行时路由，并验证 SSH 和 RustDesk 连接恢复：

```bash
sudo ip route replace 10.8.24.90/32 via 10.8.27.254 dev eno1
```

最近一次复核时，该 `/32` 路由已不存在，但 `yilin_he` 上的以下路由仍然存在：

```text
10.8.16.0/20 dev yilin_he
10.8.24.90 dev yilin_he src 10.20.0.68
```

此时 ping Windows 为 100% 丢包。RustDesk 服务仍为 `active`，仍监听 `*:21118`，而且本机执行 `nc -vz -w 3 10.8.26.5 21118` 成功。因此当前无法连接是路由问题，不是 RustDesk 服务停止，也不是屏幕捕获问题。

Windows 的请求可以经有线网络到达 Linux，但 Linux 将回复错误地送入 WireGuard，形成不对称路径；回复的源地址也变成 WireGuard 地址 `10.20.0.68`，而不是 Windows 所连接的 `10.8.26.5`。

需要立即恢复连接时，可重新添加临时 `/32` 路由，然后验证：

```bash
sudo ip route replace 10.8.24.90/32 via 10.8.27.254 dev eno1
ip route get 10.8.24.90
ping -c 3 10.8.24.90
```

该路由 **不会在重启或网络/WireGuard 重配后自动保留**；长期应修正 WireGuard `AllowedIPs`，而不是长期依赖这条手工路由。

### `AllowedIPs` 的含义与永久修复

WireGuard `[Peer]` 中的 `AllowedIPs` 有两个作用：

- 对客户端出站流量，它选择“哪些目标网络应通过此 peer 访问”，`wg-quick` 通常据此安装路由。
- 对来自 peer 的入站流量，它校验源地址是否属于该 peer 允许的范围。

它不是本机接口地址的分配方式；本机 VPN 地址由 `[Interface]` 的 `Address` 配置。服务器端的客户端 `[Peer]` 中，`AllowedIPs = 客户端 VPN IP/32` 则用于把该 VPN 地址与客户端绑定。

本机 `eno1` 地址为 `10.8.26.5/23`，WireGuard 地址为 `10.20.0.68/32`。`10.8.24.90` 落在 `10.8.16.0/20`（`10.8.16.0–10.8.31.255`）内，所以原来的 `AllowedIPs` 把 Windows 流量导向了 VPN。`10.8.16.0/20` 只有在该范围内确有资源必须经过 VPN 时才应保留；不能仅因为本机的有线 IP 也落在这个范围内就添加它。

如果整个 `10.8.16.0/20` 都是应通过有线网关访问的办公网络，可从 `/etc/wireguard/yilin_he.conf` 的 `AllowedIPs` 列表中直接删除这一项，然后运行：

```bash
sudo systemctl restart wg-quick@yilin_he
ip route get 10.8.24.90
ping -c 3 10.8.24.90
```

预期路由如下，不能再显示 `dev yilin_he`：

```text
10.8.24.90 via 10.8.27.254 dev eno1 src 10.8.26.5
```

重启 WireGuard 会短暂中断 VPN 流量。永久修复生效后，可以删除临时路由：

```bash
sudo ip route del 10.8.24.90/32
```

若该 `/20` 内仍有其他只能通过 VPN 访问的资源，则不应删除整个 `/20`，而应只从它的 CIDR 覆盖中排除 `10.8.24.90/32`。WireGuard 不支持 `!10.8.24.90/32` 这样的排除语法；也不能把 `10.8.24.90/32` 加进 `AllowedIPs`，因为那会明确把它导向 VPN。

### RustDesk 直连设置

RustDesk 的 `~/.config/rustdesk/RustDesk2.toml` 已启用：

```toml
direct-server = 'Y'
```

RustDesk 正在监听 TCP `21118`。Windows 端连接地址为：

```text
10.8.26.5:21118
```

Windows PowerShell 可检查端口：

```powershell
Test-NetConnection 10.8.26.5 -Port 21118
```

`TcpTestSucceeded` 应为 `True`。直连模式按 RustDesk 文档不加密，只应在可信网络中使用；需要加密时改用 RustDesk ID 和中继/ rendezvous 连接。

## 屏幕共享故障与处理

Windows 已能从 `10.8.24.90` 建立 direct access，用户也已在 Hyprland 分享选择器中授权 `DP-1`。失败发生在授权之后，RustDesk 的 GStreamer/PipeWire pipeline 无法进入 `PLAYING`，日志包含：

```text
Failed scrap Element failed to change its state
pw.core: port_set_io failed: No such file or directory
xdg-desktop-portal-hyprland capture node: running -> error
```

处理过程如下：

1. 重启 `xdg-desktop-portal-hyprland` 和 `xdg-desktop-portal`，重试仍失败。
2. 将旧的 `pipewire-media-session` 换成 WirePlumber，单独使用 Ubuntu WirePlumber 后仍失败：
   ```bash
   sudo apt install --no-install-recommends wireplumber
   ```
   此事务安装 Ubuntu `wireplumber`/`libwireplumber-0.4-0` 0.4.8，移除 `pipewire-media-session`；未安装 `pipewire-pulse`，未替换现有 PulseAudio。
3. 发现主要版本不一致：Ubuntu PipeWire daemon 和 RustDesk 使用的 GStreamer PipeWire 插件为 **0.3.48**，Nix Hyprland portal 的 PipeWire 客户端库为 **1.6.11**。这被列为主要疑点，但最终因果关系仍需重连结果确认。
4. 使用系统中已有的 Nix **PipeWire 1.6.11** 和 **WirePlumber 0.5.19**，没有降级 portal。
5. Nix WirePlumber 起初误读 `/usr/share/wireplumber/wireplumber.conf`（Ubuntu 0.4 配置）并以状态 78 退出；通过服务 drop-in 指定 Nix 配置和脚本目录后已正常启动。

## 当前用户服务配置

以下配置位于 `~/.config/systemd/user/`，目前不在 dotfiles 仓库的部署范围内：

```text
pipewire.service
  -> /nix/store/qldfad58fzh5k560r4fql9x1iqcynzav-pipewire-1.6.11/share/systemd/user/pipewire.service

wireplumber.service
  -> /nix/store/kaxdkpmsgxq191lwblqwka20nrbpbyna-wireplumber-0.5.19/share/systemd/user/wireplumber.service
```

`~/.config/systemd/user/wireplumber.service.d/nix.conf`：

```ini
[Service]
Environment=WIREPLUMBER_CONFIG_DIR=/nix/store/kaxdkpmsgxq191lwblqwka20nrbpbyna-wireplumber-0.5.19/share/wireplumber
Environment=WIREPLUMBER_DATA_DIR=/nix/store/kaxdkpmsgxq191lwblqwka20nrbpbyna-wireplumber-0.5.19/share/wireplumber
```

记录时 `pipewire`、`wireplumber`、`xdg-desktop-portal-hyprland`、`xdg-desktop-portal` 均为 `active`。Nix `wpctl status` 显示 daemon、portal 和 WirePlumber 客户端均使用 PipeWire `1.6.11`。

这些固定 `/nix/store/...` 路径依赖当前 store 对象；以后更新 Nix profile 或执行垃圾回收后，需要重新核对路径，最好再将已验证方案纳入声明式 Nix/dotfiles 配置。

## 下一步验证

1. 先确认 `ip route get 10.8.24.90` 显示 `dev eno1`，并成功 ping 通 Windows。
2. Windows 完全断开 RustDesk，再连接 `10.8.26.5:21118`。
3. 如出现分享选择器，重新选择并授权 `DP-1`。
4. 若画面仍失败，保留失败时间并检查新日志，不要继续盲目重启：

```bash
journalctl --user \
  -u pipewire.service -u wireplumber.service \
  -u xdg-desktop-portal-hyprland.service \
  --since '-15 minutes' --no-pager

grep -RniE 'direct access|Failed scrap|pipeline|pipewire|error' \
  ~/.local/share/logs/RustDesk/server/
```

RustDesk 日志目录为 `~/.local/share/logs/RustDesk/server/`。若新日志不再出现 `port_set_io failed`，应继续检查 RustDesk 1.5.3 与 Ubuntu GStreamer 0.3.48 `pipewiresrc` 的兼容性，而不是再次更换 WirePlumber。

## 回滚当前 Nix 服务覆盖

仅在需要恢复 Ubuntu 系统服务时执行：

```bash
rm ~/.config/systemd/user/pipewire.service
rm ~/.config/systemd/user/wireplumber.service
rm ~/.config/systemd/user/wireplumber.service.d/nix.conf
systemctl --user daemon-reload
systemctl --user restart pipewire.service wireplumber.service
systemctl --user restart xdg-desktop-portal-hyprland.service xdg-desktop-portal.service
```

回滚不会恢复已经被 APT 移除的 `pipewire-media-session`，但会回到 Ubuntu 的 PipeWire 与已安装的 WirePlumber 0.4.8。
