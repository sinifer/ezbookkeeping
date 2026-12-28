# ezBookkeeping 上游升级操作清单（custom 分支）

> 原则：**先备份 → 再检查上游差异 → 在独立分支 rebase/merge → 构建验证 → 再替换部署 → 最后合并回 custom 并记录**。
> 任何时候可回滚：旧二进制备份在 `ezbookkeeping.prev`，git 历史在 `custom`，数据文件在 `data/` 备份里。

## 0. 升级前准备（必做）

```bash
# 0.1 查看当前分支/提交/上游情况
bash /opt/ezbookkeeping-src/deploy/ezbk-upstream-check.sh

# 0.2 备份数据与配置（SQLite 数据库 + conf）
mkdir -p /www/backup
tar -czf /www/backup/ezbk-data-$(date +%Y%m%d-%H%M%S).tar.gz \
  -C /www/wwwroot/ezbookkeeping data conf

# 0.3 备份当前运行二进制（可选，deploy 脚本也会自动留 .prev）
cp -a /www/wwwroot/ezbookkeeping/ezbookkeeping /www/backup/ezbookkeeping-$(date +%Y%m%d)

# 0.4 确认工作区干净
cd /opt/ezbookkeeping-src && git status
```

## 1. 检查上游新增版本与变更

```bash
cd /opt/ezbookkeeping-src
git fetch upstream --tags --prune
git tag --list 'v*' --sort=-v:refname | head -10     # 找新版本 tag（假设为 vX.Y.Z）
git log --oneline v2.2.0..vX.Y.Z | head -50          # 看上游改动概要（含依赖/数据库/配置变更）
```
- 关注：`package.json` / `go.mod` 的最低 Go/Node 版本要求变化、SQL 迁移、`conf/ezbookkeeping.ini` 新配置项、破坏性变更（Release Notes）。
- 工具链不满足时先升级：Go 到 `/usr/local/go`、Node 到 `/usr/local/node` 并更新 `/usr/local/bin` 软链。

## 2. 在独立分支上合并上游新版（保留 custom 提交）

```bash
cd /opt/ezbookkeeping-src
git checkout custom
git status                                # 必须干净
git checkout -b upgrade/vX.Y.Z custom     # 从 custom 拉升级分支
git rebase vX.Y.Z                         # 或: git merge vX.Y.Z
```
- 有冲突时逐个文件解决（重点关注 `src/`、`pkg/`、`conf/ezbookkeeping.ini`、`package.json`），
  解决后 `git add <file> && git rebase --continue`。
- 大规模改动或冲突过多时改用合并：`git checkout -b upgrade/vX.Y.Z custom && git merge vX.Y.Z`。

## 3. 构建与本地验证（在升级分支上）

```bash
# 3.1 前端依赖 & 构建（约 8-12 分钟）
cd /opt/ezbookkeeping-src
npm install
npm run build

# 3.2 后端构建（建议按官方方式先做一次完整构建确认）
NO_DEPENDENCY_CHECK=1 ./build.sh backend --no-lint --no-test
# 可选运行测试: ./build.sh backend --no-lint        （含 go vet + go test）

# 3.3 用开发模式先验证（不碰生产运行目录）
#   前端热更新: bash deploy/ezbk-frontend-dev.sh start  → SSH 隧道 8081 访问
#   后端可用临时端口测试: 复制 conf 修改 http_port 后手动运行
```

## 4. 部署到运行目录

```bash
# 4.1 部署前端（同步 dist → public，templates）
bash deploy/ezbk-deploy.sh frontend

# 4.2 部署后端（快速编译 + 替换 + 重启 + 健康检查；失败自动回滚 .prev）
bash deploy/ezbk-backend-quick.sh
#    或完整包方式: ./build.sh package --no-lint --no-test -o ezbookkeeping-vX.Y.Z-custom.tar.gz
#    解压覆盖运行目录（保留 conf/ data/ storage/ log/）

# 4.3 验收
systemctl status ezbookkeeping --no-pager
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8080/
journalctl -u ezbookkeeping -n 80 --no-pager      # 看数据库迁移是否成功
```
- 首次启动会自动迁移 `data/ezbookkeeping.db` 表结构；登录 Web 验证：账本/交易/统计/导入/设置 页面正常。
- 如域名走 Nginx 反代：确认 `conf/ezbookkeeping.ini` 的 `domain` / `root_url` 仍正确。

## 5. 升级成功后收尾（写回 custom 分支）

```bash
cd /opt/ezbookkeeping-src
# 假设升级分支为 upgrade/vX.Y.Z，已在新版本上验证通过
git checkout custom
git merge --ff-only upgrade/vX.Y.Z        # 或 git reset --hard upgrade/vX.Y.Z（保持线性历史）
git push origin custom
git branch -d upgrade/vX.Y.Z

# 更新 CUSTOM_CHANGELOG.md：记录新基线版本、合并日期、冲突处理说明
# 更新对话记忆文件（FACT.md / 项目记录）
```
> 若升级失败需要回退：
> ```bash
> cd /opt/ezbookkeeping-src && git checkout custom && git branch -D upgrade/vX.Y.Z
> cp -a /www/wwwroot/ezbookkeeping/ezbookkeeping.prev /www/wwwroot/ezbookkeeping/ezbookkeeping
> systemctl restart ezbookkeeping
> # 如数据库已迁移不兼容，用升级前备份恢复 data/
> tar -xzf /www/backup/ezbk-data-YYYYMMDD-HHMMSS.tar.gz -C /www/wwwroot/ezbookkeeping
> ```

## 6. 升级检查清单（逐项打勾）

- [ ] 已备份 `data/`、`conf/`、旧二进制
- [ ] 已阅读上游新版本的 Release Notes / 破坏性变更 / 最低 Go、Node 版本要求
- [ ] `git fetch upstream --tags` 成功，确认目标 tag
- [ ] 在 `upgrade/vX.Y.Z` 分支完成 rebase/merge，冲突已解决
- [ ] 前端 `npm install && npm run build` 成功
- [ ] 后端构建成功（`./build.sh backend` 或 `ezbk-backend-quick.sh`）
- [ ] 生产服务重启后日志无报错、数据库迁移成功
- [ ] 浏览器登录验证核心功能（交易记录、账本、统计、导入导出、登录/2FA）
- [ ] `custom` 分支已快进合并并 push 到 `origin`
- [ ] `CUSTOM_CHANGELOG.md` 与对话记忆文件已更新
