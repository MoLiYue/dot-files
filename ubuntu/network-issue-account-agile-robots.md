# account.agile-robots.com 网络问题记录

## 问题现象

默认 DNS 查询无法解析 `account.agile-robots.com`：

```text
resolve call failed: 'account.agile-robots.com' does not have any RR of the requested type
```

直接在 `enx207bd2908543` 上查询时，还会出现：

```text
No appropriate name servers or networks for name found
```

## 原因

机器同时连接多个网络，`systemd-resolved` 会根据接口的 DNS Domain 和 DefaultRoute 设置选择 DNS 服务器。

目标网卡 `enx207bd2908543` 当前配置为：

- 地址：`192.168.8.4/23`
- DNS：`192.168.0.1`、`192.168.0.2`
- DNS Domain：`bj.agile-robots.int`
- DefaultRoute：关闭

因此，普通查询不会自动使用该网卡的 DNS，而 `eno1` 和 WireGuard 接口使用的 DNS 均没有该域名的 A 记录。

目标网卡的 DNS 可以正确解析：

```text
account.agile-robots.com → 192.168.1.9
```

## 路由检查

已有以下路由：

```text
192.168.0.0/23 via 192.168.9.254 dev enx207bd2908543
```

`192.168.1.9` 位于该网段内，所以访问目标地址的流量已经会经过 `enx207bd2908543`，无需再添加 IP 路由。当前缺少的是该域名的 DNS 分流规则。

## 一次性查询

不修改系统配置，直接指定目标网卡的 DNS：

```bash
nslookup account.agile-robots.com 192.168.0.2
```

或者：

```bash
dig @192.168.0.2 account.agile-robots.com A
```

## 临时解决方案

为该域名添加 `systemd-resolved` 按域名分流规则：

```bash
sudo resolvectl domain enx207bd2908543 \
  bj.agile-robots.int '~account.agile-robots.com'

sudo resolvectl flush-caches
```

注意：`resolvectl domain` 会替换该接口原有的域名列表，所以命令中必须保留 `bj.agile-robots.int`。`~` 前缀表示仅将该域名路由到此接口的 DNS，不把它用作搜索域。

此设置在网卡重连或系统重启后可能失效。

## 验证

```bash
resolvectl query account.agile-robots.com
ip route get 192.168.1.9
```

预期结果：

- DNS 返回 `192.168.1.9`。
- 路由输出包含 `dev enx207bd2908543`。

最后可正常查询：

```bash
nslookup account.agile-robots.com
```

## 当前状态

解决方案已确认，但由于执行环境中 `sudo` 需要密码，永久或临时系统配置尚未由自动化工具实际应用；需要在终端中手动执行上述命令。
