# CUSTOM_CHANGELOG · ezBookkeeping 定制迭代记录

> 格式：`日期 | 基线 tag | 变更说明 | 对应 commit`
> 每次修改 custom 分支后必须在此登记，并同步对话记忆文件（FACT.md）。

## 2026-12-29 · 基线 v2.2.0（commit 056a1ea2）

- 初始化工程：fork `sinifer/ezbookkeeping`，基于 `v2.2.0` 建 `custom` 分支；配置 upstream 仅 fetch。
- 服务器构建/部署环境：Ubuntu 24.04（193.22.152.20），Go 1.27.5、Node 26.15.1、npm 11.21.3。
- 运行目录 `/www/wwwroot/ezbookkeeping`（systemd 服务 `ezbookkeeping`，监听 `127.0.0.1:8080`，SQLite 数据在 `data/`）。
- 新增 `deploy/` 工作流脚本：
  - `ezbk-frontend-dev.sh` — Vite 前端热更新（:8081，代理后端 :8080）
  - `ezbk-backend-quick.sh` — 后端增量一键重编译 + 部署重启（失败自动回滚）
  - `ezbk-deploy.sh [all|frontend|backend]` — 一键部署
  - `ezbk-upstream-check.sh` — 上游版本检查
  - `ezbookkeeping.service` — systemd 单元参考
- 新增文档：`deploy/README.md`（日常工作流）、`deploy/UPGRADE_CHECKLIST.md`（上游升级清单）、`CUSTOM_CHANGELOG.md`（本文件）。

<!-- 后续修改在此追加，例如：
## 2026-01-05 · 基线 v2.2.0
- fix(前端): 修改首页标题样式
- commit: xxxxxxx
-->

## 2026-12-29 · 迭代 2：部署用户切换 ezbk + 记录注册/SSL/域名变更

- **chore(deploy): 运行用户由 www 改为专用系统用户 ezbk（uid 995）** — 原因：宝塔安全加固通过 `/etc/ld.so.preload` 加载 `libusranalyse.so` 拦截 www 用户执行命令，导致 `User=www` 的服务重启报 `Failed to execute`；新建 `ezbk` 系统用户，`chown -R ezbk:ezbk /www/wwwroot/ezbookkeeping`，systemd `ezbookkeeping.service` 改为 `User=ezbk` / `Group=ezbk`；`deploy/ezbk-backend-quick.sh`、`deploy/ezbk-deploy.sh` 内 chown 同步改为 `ezbk:ezbk`；实测快速重编译部署正常（约 31 秒，HTTP 200）。
- **部署配置变更（服务器 conf，不随源码提交）**：
  - `conf/ezbookkeeping.ini`：`[user] enable_register = false`（关闭新账号注册，前端 `server_settings.js` `_[r]=0` 隐藏注册入口，`/api/register.json` 返回 api not found）；`[security] secret_key` 设为 64 位随机值；`domain = jz.imsg.nl`、`root_url = https://jz.imsg.nl/`。
  - 访问域名 `jz.imsg.nl`：宝塔站点 + `extension/jz.imsg.nl/proxy.conf` 反代 127.0.0.1:8080（顶部含静态资源正则反代，避免被宝塔 vhost 自带 js/css/图片正则拦截 404 白屏）；SSL 由用户在宝塔面板手动部署并开启强制 HTTPS。
  - certbot 证书与自动续签已全部撤除（`certbot.timer` disabled），备份在 `/root/backup/ssl-removal-20261229/`。
