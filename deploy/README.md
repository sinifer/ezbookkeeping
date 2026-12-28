# ezBookkeeping 自用定制分支（custom）工作流

- 仓库：`git@github.com:sinifer/ezbookkeeping.git`（fork 自 `mayswind/ezbookkeeping`）
- 分支：`custom`（基线 tag `v2.2.0`，commit `056a1ea2`）
- upstream：`https://github.com/mayswind/ezbookkeeping.git`（仅 fetch，禁止 push：push URL 已设为 `no_push`）
- 服务器源码目录：`/opt/ezbookkeeping-src`
- 服务器运行目录：`/www/wwwroot/ezbookkeeping`（systemd 服务 `ezbookkeeping`，监听 `127.0.0.1:8080`）
- 构建环境：Go 1.27.5（`/usr/local/go`）+ Node 26.15.1 / npm 11.21.3（`/usr/local/node`）+ gcc

## 目录说明

| 路径 | 说明 |
|---|---|
| `/opt/ezbookkeeping-src` | 源码仓库（git，分支 `custom`） |
| `/www/wwwroot/ezbookkeeping` | 运行目录：`ezbookkeeping` 二进制、`public/`（前端构建产物）、`templates/`、`conf/ezbookkeeping.ini`、`data/`（SQLite 数据库）、`storage/`、`log/` |
| `/etc/systemd/system/ezbookkeeping.service` | systemd 服务（User=www，WorkingDirectory=/www/wwwroot/ezbookkeeping） |
| `/www/wwwroot/ezbookkeeping/conf/ezbookkeeping.ini` | 运行配置（`http_addr=127.0.0.1`、`http_port=8080`） |

## 日常修改流程

### 1) 改前端 → 自动刷新（热更新）
```bash
# 服务器上启动 Vite dev server（:8081，API 自动代理到后端 :8080）
bash /opt/ezbookkeeping-src/deploy/ezbk-frontend-dev.sh start
# 本机开 SSH 隧道访问（推荐，不对公网开放 8081）
ssh -i ~/.ssh/keys/id_ed25519_1932215220 -L 8081:127.0.0.1:8081 root@193.22.152.20
# 浏览器打开 http://localhost:8081 —— 改 src/ 下 .vue/.ts/.scss 保存即自动刷新
bash /opt/ezbookkeeping-src/deploy/ezbk-frontend-dev.sh stop   # 用完停止
```
- 后端保持在 8080 运行（生产二进制或开发模式均可），Vite 的 proxy 会把 `/server_settings.js` 等接口/请求转发给后端。
- 正式构建/发布前端用 `bash deploy/ezbk-deploy.sh frontend`（3 核 VPS 上较慢，约 8–12 分钟，请耐心等）。

### 2) 改后端 → 一键快速重编译
```bash
bash /opt/ezbookkeeping-src/deploy/ezbk-backend-quick.sh
```
- 只做增量 `go build`（不走 `build.sh` 里的 `go build -a`），几秒~几十秒；自动备份旧二进制为 `ezbookkeeping.prev`、替换、重启、健康检查，失败自动回滚。
- 手动只编译不部署：`cd /opt/ezbookkeeping-src && go build -o ezbookkeeping-dev ezbookkeeping.go`

### 3) 一键部署（前后端都改完时）
```bash
bash /opt/ezbookkeeping-src/deploy/ezbk-deploy.sh          # 前端+后端
bash /opt/ezbookkeeping-src/deploy/ezbk-deploy.sh frontend # 只前端
bash /opt/ezbookkeeping-src/deploy/ezbk-deploy.sh backend  # 只后端
```

### 4) 只改配置（免编译）
```bash
vi /www/wwwroot/ezbookkeeping/conf/ezbookkeeping.ini
systemctl restart ezbookkeeping
```
- 以后绑定域名走 Nginx 反代时，需要改 `conf/ezbookkeeping.ini`：`domain = 你的域名`、`root_url = https://你的域名/`、`http_addr = 127.0.0.1`；然后 Nginx 反向代理到 `http://127.0.0.1:8080`（`client_max_body_size` 按需，例如 20m）。

## 提交与版本迭代记录（约定）

每次完成修改后：
```bash
cd /opt/ezbookkeeping-src
git add -A
git commit -m "feat|fix|docs|style|chore(模块): 简要说明"
git push origin custom
```
1. **同步更新 `CUSTOM_CHANGELOG.md`**（记录基线版本、改动点、日期、提交号）。
2. **同步更新对话记忆文件**（FACT.md / 项目记录）。
3. 涉及配置或部署变更时，同步更新 `deploy/README.md`。

## 常用命令

```bash
systemctl status ezbookkeeping        # 服务状态
systemctl restart ezbookkeeping       # 重启
journalctl -u ezbookkeeping -n 100    # 服务日志
tail -f /www/wwwroot/ezbookkeeping/log/*.log
bash deploy/ezbk-upstream-check.sh    # 检查上游新版
```
