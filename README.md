# Debian OpenRC SSH Container

基于 `debian:stable-slim` 构建的轻量容器镜像，内置 **OpenRC**（作为 PID 1）与 **OpenSSH**，支持通过 GitHub Actions 自动构建并推送到 GHCR。

## 特性

- **基于 Debian Stable Slim**：生态完整，兼容性好。
- **内置 OpenRC**：可在容器内直接使用 `rc-service` / `rc-update` 管理后台服务。
- **安全初始化**：
  - 构建阶段清理默认 SSH 主机密钥，改为容器首次启动时生成。
  - 通过环境变量注入 SSH 公钥或 `root` 密码，避免敏感信息进入镜像层。
- **自动构建发布**：推送 `main` 分支自动发布 `latest`，支持手动触发指定版本号标签。

## 目录结构

```text
.
├── .github/workflows/docker-build.yml   # GitHub Actions 自动构建并推送 GHCR
├── Dockerfile                           # 镜像构建文件
├── docker-entrypoint.sh                 # 启动初始化脚本
└── README.md
