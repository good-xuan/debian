# Debian Xray Container (`debian-xray`)

基于 `debian:stable-slim` 的 Xray-core 双入站容器镜像。启动时按需下载 GitHub `releases/latest` 正式版 Xray-core，自动生成并持久化密钥与自签 TLS 证书，输出带 **SHA-256 证书指纹校验** 的客户端分享链接。

## 分支文件结构

```text
.
├── .github/workflows/docker-build.yml   # GitHub Actions 构建并推送 GHCR
├── Dockerfile                           # Debian 基础镜像构建文件
├── README.md                            # 分支说明与使用文档
└── entrypoint.sh                        # 初始化、生成配置、打印链接并启动 Xray
```

## 核心功能

- **双协议入站**
  - **VLESS**（`tag: vless-xhttp-tls`）：`XHTTP` + `TLS 1.3`（`alpn: ["h2"]`）+ `ML-KEM-768`（`VLESS Encryption`）+ 可选 `flow: xtls-rprx-vision`（TCP）。
  - **Hysteria 2**（`tag: hy2-tls`）：`Hysteria v2` + `TLS 1.3`（`alpn: ["h3"]`）（UDP）。
- **状态持久化**：UUID、XHTTP 路径、Hysteria 2 认证密码、`ML-KEM-768` 密钥及自签 TLS 证书 JSON 对象均保存至 `/app/.sys_data`（权限 `600`，原子写入）。
- **证书指纹校验**：调用 `xray tls hash` / `xray tls certChainHash` 计算自签证书 SHA-256 指纹，并在分享链接中使用：
  - VLESS：`pcs=<SHA256>`
  - Hysteria 2：`pinSHA256=<SHA256>`
- **安全启动流程**：启动前自动执行 `xray run -test` 校验配置；支持 `TEST_ONLY=1` 仅测试配置不启动。
- **代理头信任**：VLESS 入站配置 `trustedXForwardedFor: ["CF-Connecting-IP", "X-Real-IP"]`。
- **出站与 DNS**：内置 `https+local://1.1.1.1/dns-query`、`freedom`（`tcpcongestion: bbr`、`domainStrategy: UseIPv4v6`）与 `blackhole` 出站。

## 环境变量

| 变量名 | 默认值 | 说明 |
| --- | --- | --- |
| `SERVER_PORT` / `PORT` | `3000` | VLESS 监听端口（TCP） |
| `HY2_PORT` | 同 `PORT` | Hysteria 2 监听端口（UDP） |
| `CDN_HOST` | `www.visa.com.sg` | VLESS 分享链接中的连接地址 |
| `HY2_HOST` | 同 `CDN_HOST` | Hysteria 2 分享链接中的连接地址（建议直连服务器 IP/域名，UDP 不经 CDN） |
| `CUSTOM_DOMAIN` | `www.visa.com.sg` | 自签 TLS 证书域名及客户端 `sni` |
| `LINK_NAME` | `Node` | 分享链接备注名（Hysteria 2 自动追加 `-HY2`） |
| `LINK_PORT` | `443` | VLESS 分享链接中的端口 |
| `HY2_LINK_PORT` | 同 `HY2_PORT` | Hysteria 2 分享链接中的端口 |
| `FLOW` | `xtls-rprx-vision` | VLESS `flow` 设置（置空则不写 `flow`） |
| `UUID` | 自动生成并持久化 | VLESS 用户 UUID |
| `XHTTP_PATH` | 随机 `/xxxx` 并持久化 | XHTTP 路径 |
| `HY2_AUTH` | 随机 32 位 hex 并持久化 | Hysteria 2 认证密码 |
| `VLESS_DECRYPTION` | `xray vlessenc` 生成 | 服务端 `ML-KEM-768` 解密参数 |
| `VLESS_ENCRYPTION` | `xray vlessenc` 生成 | 客户端 `ML-KEM-768` 加密参数 |
| `FORCE_UPDATE` | `0` | 设为 `1` 时强制重新下载 Xray-core |
| `TEST_ONLY` | `0` | 设为 `1` 时仅生成并校验配置，不启动 Xray |

## 运行示例

首次启动前先在宿主机创建空的状态文件（避免 Docker 单文件挂载时误创建为目录）：

```sh
mkdir -p data && touch data/.sys_data
```

启动容器（合并至 `main` 前，手动构建的默认镜像标签为 `:debian-xray`；合并至 `main` 后可使用 `:latest`）：

```sh
docker run -d --name debian-xray \
  -p 3000:3000/tcp \
  -p 3000:3000/udp \
  -v "$(pwd)/data/.sys_data:/app/.sys_data" \
  -e SERVER_PORT=3000 \
  -e CUSTOM_DOMAIN="your.domain.com" \
  -e CDN_HOST="your.domain.com" \
  -e HY2_HOST="your.server.ip" \
  -e LINK_NAME="MyNode" \
  ghcr.io/good-xuan/debian:latest
```

查看生成的客户端分享链接与 SHA-256 指纹：

```sh
docker logs debian-xray
```

> 说明：本脚本默认下载 GitHub `releases/latest` 正式版（与 pre-release 文档可能存在字段差异），VLESS 入站保留了 `settings.clients` 字段名。若后续正式版调整为新字段名（如 `settings.users`），可按实际版本兼容性同步更新。
