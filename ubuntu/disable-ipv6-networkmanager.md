# 使用 NetworkManager 禁用 IPv6

## 问题现象

已通过 nmtui 将 IPv6 设置为 `Disabled`，但 `ip address` 仍能看到：

- `::1`：IPv6 本地回环地址。
- `fe80::…`：链路本地地址。

已确认以下 NetworkManager 配置均已保存为 `ipv6.method=disabled`：

| 配置名称 | 接口 |
| --- | --- |
| `eno0` | `eno1` |
| `Wired connection 2` | `enx207bd2908543` |
| `yilin_he` | `yilin_he`（WireGuard） |

当前没有全局 IPv6 地址和默认 IPv6 路由，但两个有线接口的 `disable_ipv6` 仍为 `0`，说明已保存的配置尚未在相应接口上生效。

## 原因

nmtui 不是简单地直接修改文本文件，而是通过 NetworkManager 修改并保存连接配置。

但需要区分两个状态：

1. **Edit a connection**：修改已保存的连接配置。
2. **Deactivate / Activate**：停用再启用连接，将配置应用到正在运行的接口。

只修改配置，不一定会重新应用所有运行中连接的设置。对本次 `ipv6.method=disabled` 的修改，应重新激活连接。

`ignore` 与 `disabled` 也不同：

- `ignore`：NetworkManager 不配置 IPv6，但不保证禁用内核中的 IPv6。
- `disabled`：连接激活时，NetworkManager 应禁用该接口的 IPv6，并设置对应的 per-interface sysctl。

## 使用 TUI 应用配置

直接打开连接激活界面：

```bash
nmtui-connect
```

也可以运行 `nmtui`，然后选择 **Activate a connection**。

分别对以下连接执行 **Deactivate**，然后再执行 **Activate**：

1. `eno0`
2. `Wired connection 2`

注意：

- 操作期间相应网络会短暂断开；远程操作时应避免断开除正在使用的连接之外的所有备用连接。
- 不需要重启系统。
- 不需要重启 NetworkManager 服务。
- 不需要禁用或重置物理网卡本身，只需重新激活 NetworkManager 连接。
- 后续激活连接时会自动使用已保存的配置。

## 验证

```bash
sysctl net.ipv6.conf.eno1.disable_ipv6 \
       net.ipv6.conf.enx207bd2908543.disable_ipv6

ip -6 address show
```

两个接口的 sysctl 应变为：

```text
net.ipv6.conf.eno1.disable_ipv6 = 1
net.ipv6.conf.enx207bd2908543.disable_ipv6 = 1
```

相应接口的 `fe80::…` 地址应消失。

仅按 NetworkManager 连接禁用 IPv6 时，回环接口的 `::1` 仍可能存在，全局 `net.ipv6.conf.*.disable_ipv6` 也仍可能为 `0`；这不表示单个连接的设置未生效。

也可检查单个接口：

```bash
nmcli --fields GENERAL.DEVICE,GENERAL.STATE,GENERAL.CONNECTION,IP6.ADDRESS,IP6.GATEWAY,IP6.ROUTE \
      device show eno1
```

## 可选：全系统禁用 IPv6

如果还需要禁用回环接口、未来新建的接口以及不受 NetworkManager 管理的接口上的 IPv6，可额外使用 sysctl。

创建 `/etc/sysctl.d/40-disable-ipv6.conf`：

```bash
sudo tee /etc/sysctl.d/40-disable-ipv6.conf >/dev/null <<'EOF'
net.ipv6.conf.all.disable_ipv6 = 1
net.ipv6.conf.default.disable_ipv6 = 1
net.ipv6.conf.lo.disable_ipv6 = 1
EOF
```

立即加载并持久保存：

```bash
sudo sysctl --system
```

验证：

```bash
ip -6 -brief address show
cat /proc/net/if_inet6
```

两条命令均应没有输出。

这一项是可选的全局措施；如果只是要让 NetworkManager 管理的网卡禁用 IPv6，应先用 `nmtui-connect` 重新激活连接并检查结果。
