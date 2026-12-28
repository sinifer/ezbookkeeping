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
