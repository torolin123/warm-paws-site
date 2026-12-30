# 暖爪救助 · 容器化静态站点

「暖爪救助」流浪狗救助站主题的静态网站，打包成单个容器：Caddy 托管静态页面，另带一个只监听回环地址（`127.0.0.1:10000`）的内部服务 `rt-core`，由 `WS_PATH` 指定的路径前缀转发进去。

## 目录

| 文件 | 作用 |
|---|---|
| `Dockerfile` | 单容器镜像：Caddy（前门）+ rt-core（内部服务） |
| `Caddyfile` | 静态站托管 + 路径转发规则 |
| `entrypoint.sh` | 读环境变量、生成内部服务配置、渲染私有入口页、拉起两个进程 |
| `sub-template.html` | 私有入口页模板（运行时渲染到 `/<UUID>`） |
| `site/` | 网站静态页面（可替换） |
| `docker-compose.yml` | 本地 / Compose 部署 |
| `.github/workflows/` | Fork 后自动构建镜像并推送到你自己的 GHCR |

## 环境变量

| 变量 | 必填 | 默认 | 说明 |
|---|---|---|---|
| `UUID` | 是 | 无 | 私有入口页后缀，也是内部服务的访问密钥（标准 UUID 格式，`cat /proc/sys/kernel/random/uuid` 生成） |
| `WS_PATH` | 否 | `/ray` | 转发到内部服务的路径前缀，**务必改**成别人猜不到的，例如 `/a8f3-media-stream` |
| `PORT` | 否 | `3000` | 容器对外端口（平台要求多少就填多少） |
| `LOG_LEVEL` | 否 | `warn` | 内部服务日志级别，排查问题时改 `info` |

## 部署

**方式一：镜像**

1. Fork 本仓库（仓库名用小写英文，例如 `warm-paws-site`）；
2. Actions 页启用工作流，跑一次 —— 镜像出现在 `ghcr.io/<你的用户名>/warm-paws-site:latest`；
3. 把该 package 的可见性设为 Public；
4. 部署平台新建应用时填这个镜像地址，并配置上面三个环境变量。

**方式二：上传源码**

把本目录打包上传，平台按 Dockerfile 构建。构建时需要能访问 GitHub 拉取内部服务的二进制（约 30 MB）。若你的网络拉取慢，可换成自己的镜像：

```bash
docker build --build-arg CORE_SRC=$(printf '%s' 'https://你的地址/payload.tgz' | base64) -t warm-paws-site .
```

## 私有入口页

部署完成后浏览器打开：

```
https://<你的域名>/<你的 UUID>
```

页面会现场拼好一串可导入客户端的链接，点 **Copy link**，到客户端的「从剪贴板导入」里粘贴即可。这个地址不要发给别人。

## 本地自检

```bash
cp .env.example .env   # 填好 UUID
docker compose up -d
curl -I http://127.0.0.1:3000/        # 200，静态站
```
