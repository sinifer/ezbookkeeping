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

## 2026-12-29 · 迭代 3：品牌文字替换为「记账本」

- 将用户可见的 “ezBookkeeping” 品牌文字替换为「记账本」：前端 `src/locales/*.json`（仅改 value，key 不变）、`src/index.html`/`desktop.html`/`mobile.html`（title、apple-mobile-web-app-title、description、noscript）、`vite.config.ts` PWA manifest（name/short_name/description）、桌面/移动登录与解锁等页面页脚（Powered by 记账本）、AboutDialog/AboutPage 文案；后端 `pkg/locales/*.go` 的 `AppName` 改为「记账本」（邮件/2FA 发行方显示）。
- 保留未改：locale key 名、日志前缀、导入格式内部字段、沙箱消息签名、组件 name、`pkg/core/application.go` 的 `ApplicationName`（HTTP 头/MCP 等技术标识），以及图形 Logo/favicon 图片文件。
- 构建部署：前端 `NODE_OPTIONS=--max-old-space-size=4096 bash deploy/ezbk-deploy.sh frontend`（3 核 4G 机器上约 13 分钟，默认堆会 OOM），后端 `deploy/ezbk-backend-quick.sh`；线上验证 `<title>`=记账本、manifest name/short_name=记账本、欢迎语“欢迎使用 记账本”。

## 2026-12-30 · 迭代 4：去掉登录页底部横线/版本信息 + 构建迁移到 56

- **fix(login)**：桌面端 `src/views/desktop/LoginPage.vue` 删除 `<v-divider class="mt-2 mb-3" />` 与 `.auth-powered-by`（Powered by 记账本 v版本）块及未用 `version` 解构；移动端 `src/views/mobile/LoginPage.vue` 删除两处 `.login-page-powered-by` 块，并移除未用的 `openExternalUrl`（否则 `vue-tsc` 报 TS6133 构建失败）。其它认证页（忘记密码/解锁/验证/重置/OAuth）页脚保留。
- **chore(deploy)**：新增 `deploy/ezbk-build-on-56.sh`（在构建机 198.2.219.56 构建前端/后端并输出到 `/opt/ezbookkeeping-builds/`）与 `deploy/ezbk-deploy-from-56.sh`（在运行机 193.22.152.20 从 56 拉取产物部署重启）。原因：.20 仅 3 核 3.8G，`npm run build` 会把内存/swap 打满卡死；构建环境迁移到 56（8核15G，Go 1.27.5、Node 26.15.1、gcc 13.3），.20 已清理源码与 Go/Node 工具链及旧迁移备份（释放约 6G）。
- 已在 56 构建、20 拉取部署并验证：`https://jz.imsg.nl/` 200，登录页桌面 chunk 中 `Powered by` 由 6 处降为 5 处（仅剩其它认证页）。

## 2026-12-30 · 迭代 5：注册需校验 sinifer 密码 + 验证邮箱页去页脚

- **fix(verify-email)**：桌面端 `src/views/desktop/VerifyEmailPage.vue` 删除底部 `<v-divider>` 横线与 `.auth-powered-by`（Powered by 记账本 v版本）块及未使用的 `version`/`getClientDisplayVersion` 引用；构建产物中 `Powered by` 出现次数由 5 降为 4（仅剩忘记密码/解锁/重置/OAuth）。
- **feat(signup)**：开启自助注册（`.20` conf `[user] enable_register = true`），但仍须验证管理员账号密码：
  - 后端 `pkg/settings/setting.go` 新增 `[user] register_verify_username` 配置（`.20` 设为 `sinifer`）；`pkg/models/user.go` 的 `UserRegisterRequest` 新增 `verifyPassword`；`pkg/api/users.go` `UserRegisterHandler` 在校验通过后查 `sinifer` 用户并用 `IsPasswordEqualsUserPassword` 比对 `verifyPassword`，缺失或错误返回 `errs.ErrUserPasswordWrong`（201011 password is wrong / 前端显示“密码错误”），防止绕过前端直接调注册接口。
  - 前端 `src/models/user.ts` User/UserRegisterRequest 增加 `verifyPassword`；`src/views/base/SignupPageBase.ts` 必填校验；`src/views/desktop/SignupPage.vue` 与 `src/views/mobile/SignupPage.vue` 新增「注册验证密码」输入框；`src/locales/zh_Hans.json` / `en.json` 新增对应文案。
  - `.20` conf 备份 `/root/backup/ezbookkeeping.ini.bak-before-register-*`。
  - 测试：缺失/错误 verifyPassword → 201011 password is wrong；临时测试用户密码正确 → 注册成功（测后已删除临时用户并恢复 `register_verify_username = sinifer`）；线上 `/server_settings.js` `_[r]=1`，登录页「创建新账号」可见。


## 2026-12-30 · 迭代 6：创建账号点击时弹窗校验 sinifer 密码

- **feat(signup-gate)**：用户反馈点击「创建新账号」直接进注册页没有密码提示。登录页改为点击时先弹密码验证：
  - 后端新增 `POST /api/verify_register_password.json`（`pkg/api/users.go` `UserVerifyRegisterPasswordHandler`，`UsersApi` 嵌入 `ApiUsingDuplicateChecker`，校验 `register_verify_username` 账号密码并带失败次数限流；`pkg/models/user.go` 新增 `UserVerifyRegisterPasswordRequest`；`cmd/webserver.go` 挂载路由，仅注册开启时可用）。
  - 前端 `src/lib/services.ts` 新增 `verifyRegisterPassword`；新增 `src/lib/register_verification.ts` 在内存中传递已验证密码；桌面/移动 `LoginPage.vue` 点击「创建新账号」改为弹窗/底部密码输入面板，验证成功后才跳转 `/signup` 并预填注册表单 `verifyPassword`；`SignupPageBase.ts` 读取已验证密码。服务端 `register.json` 仍强制校验，防止绕过。
  - 测试：空密码 200000；错误密码 201011 password is wrong；临时测试用户正确密码返回 true（测后已软删除并恢复 `register_verify_username = sinifer`）；构建产物包含新接口调用。


## 2026-12-30 · 迭代 7：交易新增手续费 / 实收金额，并在列表、统计、首页展示

- **feat(fee-net)**：商家收款手续费与实收金额：
  - 后端 `pkg/models/transaction.go` Transaction 新增 `FeeAmount`（数据库 `fee_amount` 列，`xorm:"NOT NULL DEFAULT 0"`，通过 `database update` 自动加列，旧数据默认 0）；`TransactionCreateRequest`/`TransactionModifyRequest` 新增 `feeAmount`（`min=0`）；`TransactionInfoResponse` 新增 `feeAmount`/`netAmount`（`netAmount = sourceAmount - feeAmount`，后端计算）；`pkg/api/transactions.go` 创建/修改校验手续费不大于金额，`TransactionCreateHandler`/`TransactionModifyHandler`/`createNewTransactionModel`/统计接口映射更新；`pkg/errs/transaction.go` 新增 49 号错误 `ErrTransactionFeeAmountInvalid`（205049）。
  - 统计与汇总：`pkg/services/transactions.go` 的 GetAccountsTotalIncomeAndExpense / GetAccountsAndCategoriesTotalInflowAndOutflow / GetAccountsAndCategoriesMonthlyInflowAndOutflow 增加 fee/net 聚合（查询列加 `fee_amount`），`TransactionTotalAmount`/`TransactionAmountsAndCurrency`/`TransactionAmountsResponseItemAmountInfo`/`TransactionStatisticResponseItem` 增加 feeAmount/netAmount；`/transactions/amounts.json` 与 `/transactions/statistics.json` 返回两项汇总。
  - 前端：`src/models/transaction.ts` 增加 feeAmount/netAmount 字段及请求/响应类型；桌面 `EditDialog.vue` 与移动 `EditPage.vue` 收入交易新增「手续费」输入与只读「实收金额」（自动 = 金额 - 手续费），`TransactionEditPageBase.ts` 负责计算、校验（手续费不能大于交易金额）及类型切换清零；桌面 `ListPage.vue` 新增手续费/实收金额两列与顶部总手续费/总实收金额，移动 `ListPage.vue` 行内及月度合计显示；桌面统计页 `statistics/TransactionPage.vue` 概览新增总手续费/总实收金额；首页桌面/移动 `PeriodIncomeExpenseWidget.vue`、`MonthlyExpenseOverviewWidget.vue` 及 `stores/overview.ts`、`PeriodStatisticsWidgetBase.ts`、`src/stores/transaction.ts`、`src/stores/statistics.ts` 等显示手续费/实收金额；`src/locales/zh_Hans.json`/`en.json` 新增文案及错误翻译。
  - 部署：`.20` 执行 `database update` 新增 `fee_amount` 列；测试新增 fee 300→net 9700、修改 fee 500→net 9500、超限返回 205049、统计汇总一致、`vue-tsc` 与 `go test` 通过。


## 2026-12-31 · 迭代 8：账户对账单新增手续费 / 实收金额两列

- **feat(reconciliation)**：用户反馈账户「对账单」表格没有手续费与实收金额两栏。
  - `src/views/base/accounts/ReconciliationStatementPageBase.ts` 新增 `getDisplayFeeAmount` / `getDisplayNetAmount`（仅收入交易显示，非收入显示 `-`；按币种/隐藏金额/默认币种格式化），并在 `getExportedData` 的 CSV/TSV/SSV 导出表头与数据行中在「金额」后加入「手续费」「实收金额」两列。
  - 桌面端 `src/views/desktop/accounts/list/dialogs/ReconciliationStatementDialog.vue` 表格 headers 与 cell template 新增 `feeAmount`（手续费）和 `netAmount`（实收金额，收入高亮）两列；移动端 `src/views/mobile/accounts/ReconciliationStatementPage.vue` 交易行内新增手续费/实收金额显示。对账单接口原已返回 feeAmount/netAmount，无需改后端。
  - `vue-tsc --noEmit` 通过；在 .56 构建并部署到 .20。


## 2026-12-31 · 迭代 9：账户余额按实收金额（收入 − 手续费）计算

- **fix(balance)**：用户要求加入手续费/实收金额两栏后，账户余额运算逻辑同步修改：
  - `pkg/models/transaction.go` 新增 `Transaction.GetBalanceAmount()`：收入类型返回 `Amount - FeeAmount`（实收金额），其它类型仍返回 `Amount`。
  - `pkg/services/transactions.go` 所有影响账户余额的计算统一改用 `GetBalanceAmount()`：对账单/余额趋势的累计余额与总收入（`GetAllTransactionsInOneAccountWithAccountBalanceByMaxTime`、`GetAllAccountsDailyOpeningAndClosingBalance`）、新增交易 `doCreateTransaction`、修改交易 `ModifyTransaction`（含收入↔支出/转账类型切换、跨账户移动、手续费变化）、删除交易 `DeleteTransaction`；收入交易现在按实收金额入账，`账户余额 = 原余额 + (收入金额 - 手续费)`。
  - `pkg/cli/user_data.go` 校验账户余额、`pkg/mcp/add_transaction_tool_handler.go` 预览余额同步改用 `GetBalanceAmount()`。
  - 部署后在 `.20` 备份 SQLite 并执行一次性余额校正 SQL：对每个账户扣减未删除收入交易的 `fee_amount` 合计（历史余额此前按毛收入入账）；校正后账户余额与对账单期末余额一致。测试新增/修改/删除带手续费交易余额变化正确。


## 2026-12-31 · 迭代 10：登录页创建账号验证弹框文案调整

- **style(login)**：`src/locales/zh_Hans.json` 中 `Enter the password of the sinifer account to create a new account` 的中文译文由「请输入 sinifer 账号的密码以创建新账号」改为「请输入登录密码，验证通过后才能注册新账号。」（key 不变，桌面端登录页弹窗、移动端提示与注册页占位共用；后端校验逻辑不变）。
- 构建部署：56 执行 `bash deploy/ezbk-build-on-56.sh frontend`；20 执行 `bash /root/ezbk-deploy-from-56.sh frontend`，健康检查 200。
- 验收：线上 `https://jz.imsg.nl/js/zh_Hans-DlLrrk0l.js` 包含新文案且旧文案已消失。
- **commit**：`1eb9d349`（已推送 `origin/custom`）。


## 2026-12-31 · 迭代 11：忘记密码页删除底部分隔线与版本信息

- **fix(forget-password)**：桌面端 `src/views/desktop/ForgetPasswordPage.vue` 删除底部 `<v-divider class="mt-2 mb-3" />` 与 `.auth-powered-by`（Powered by 记账本 v版本）块，并移除未再使用的 `getClientDisplayVersion` 导入与 `version` 变量；保留语言切换按钮与返回登录链接。移动端无独立忘记密码页，沿用该页面。
- 构建部署：56 执行 `bash deploy/ezbk-build-on-56.sh frontend`；20 执行 `bash /root/ezbk-deploy-from-56.sh frontend`，健康检查 200。
- 验收：部署产物 `js/desktop-*.js` 中 ForgetPasswordPage 组件区间已不含 `Powered by`/`auth-powered-by`/`v-divider`（其它认证页如 ResetPassword/Unlock/OAuth 页脚未改动）。
- **commit**：`1c444f4d`（已推送 `origin/custom`）。


## 2026-12-31 · 迭代 12：全面清理所有页面剩余 Powered by 与底部分隔线

- **fix(auth)**：全站扫描源码 `Powered by` / `auth-powered-by` / `login-page-powered-by`，清理剩余所有认证页：
  - `src/views/desktop/UnlockPage.vue`：删除底部 `<v-divider class="mt-2 mb-3" />` 与 `.auth-powered-by`（Powered by 记账本 v版本），移除 `version` 解构。
  - `src/views/desktop/ResetPasswordPage.vue`：删除底部分隔线与 `.auth-powered-by`，移除 `getClientDisplayVersion` 导入和 `version` 变量。
  - `src/views/desktop/OAuth2CallbackPage.vue`：删除底部分隔线与 `.auth-powered-by`，移除 `useLoginPageBase` 的 `version` 解构。
  - `src/views/mobile/UnlockPage.vue`：删除 `f7-block-footer` 与 `f7-toolbar` 两处 `.login-page-powered-by`（Powered by 记账本版本），移除未使用的 `openExternalUrl`、`version` 解构。
  - 说明：`LoginPage.vue` 中保留的两处 `v-divider` 是登录方式之间的分隔（非底部分隔线）；`SignupPage.vue` 中 `v-divider` 为分类分隔。登录页、验证邮箱页、忘记密码页此前迭代已清理。
- 构建部署：56 执行 `bash deploy/ezbk-build-on-56.sh frontend`；20 执行 `bash /root/ezbk-deploy-from-56.sh frontend`，健康检查 200。
- 验收：部署后的 `public/js/**` 全文检索已无 `Powered by`、`auth-powered-by`、`login-page-powered-by`。
- **commit**：`c19dcd8`（已推送 `origin/custom`）。
