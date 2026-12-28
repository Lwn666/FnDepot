# Agent 浏览器（fn-agent-browser）

让 AI Agent 在飞牛 NAS 上操作真实网页；遇到登录、验证码、关键确认或文件选择时，随时在飞牛 App 或浏览器中实时观察并接管操作。

> **1.2.43-rc.1 测试版与许可说明**
>
> 当前索引指向 [Lwn666/fn-agent-browser v1.2.43-rc.1](https://github.com/Lwn666/fn-agent-browser/releases/tag/v1.2.43-rc.1) 的**未签名测试包**（`fn-agent-browser-1.2.43-unsigned-debug.fpk`，166,893,702 字节，SHA-256：`4c80dfab5f069445ac8004434f67a85b35f3679b01be7dbc0d633b11b34f476c`）。
> - 基于提交 `21ccb98a40d0fd35eeb2a7cab57f59faa5a4c4b9`（1.2.42）的本地 1.2.43 上架前优化候选构建（含尚未合入 `main` 的候选改动）。
> - 未经飞牛开发者证书签名（不含 `META-INF/` 签名目录），仅限 fnOS x86_64 测试使用。
> - 内嵌第三方组件（Google Chrome for Testing 二进制与 `@trimjs/web-app` SDK）的再分发许可尚待确认，且需使用正式开发者证书签名后，方可提交飞牛应用中心。

## 功能简介

- **真实浏览器与持久登录态**：浏览器运行在 NAS 上，复用 NAS 的网络位置；可为不同任务配置独立的浏览器环境，保留各自的 Cookie 与登录状态。
- **实时观察与人工接管**：通过本机命令行（`fn-agent-browser`）、远程令牌或可选 MCP 接入可信的 AI Agent；在手机或电脑上实时查看标签页，需要人工处理时点击「接管」，完成后「交还」给 Agent。
- **首页快捷入口、收藏与历史**：接管后可从首页直达常用网址，管理快捷入口、收藏当前页、查找或清除历史，按飞牛用户与浏览器环境分别保存。
- **接管文件上传与下载**：管理员分别开启开关后，可在接管面板上传本机文件交给网页，或接收当前标签下载并保存到授权目录；传输结束或取消后自动恢复空闲检查。
- **按环境空闲休眠**：支持按浏览器环境设置空闲自动休眠与手动唤醒，降低常驻资源占用。

> 本应用不提供大模型服务，请自备可信的 AI Agent。

## 架构与权限说明

- **运行身份与依赖**：以应用用户 `package` 运行（`run-as: package`）；依赖 `nodejs_v22`；内嵌 Chrome for Testing 159（已剔除 `WidevineCdm`）；仅支持 `x86`（x86-64）飞牛 NAS。
- **系统版本要求**：`manifest` 最低系统版本为 `1.2.0`；自定义共享目录 ACL 检查依赖 fnOS `trim.file.userAcl` 接口（需系统 `1.2.0401`、App `1.34.0` 及以上），不可用时使用默认目录。
- **网络入口与端口**：
  - Web 管理界面通过飞牛统一网关 Socket `app.sock`（路径 `/app/fn-agent-browser/`，`micro_app = true`，`checkport = false`）提供，无固定对外 `service_port`。
  - 远程命令行端口 `18770` 默认仅监听本机 `127.0.0.1`；可选 MCP 端口 `18771` 默认关闭；回环地址访问、`file://` 等本地协议与上传/下载开关默认均关闭。
- **声明资源与权限（`config/resource`）**：
  - API 权限范围：`trim.file.sharedAccess`、`trim.file.path`、`trim.file.userAcl`（用于目录选择、路径校验及应用/当前用户 ACL 核对）。
  - 命令行导出：`bin/fn-agent-browser`（经 `usr-local-linker` 链接）。
  - 共享目录：`fn-agent-browser`（`data-share`）。
- **数据位置与隔离**：
  - 应用数据与浏览器环境位于 `/volN/@appdata/fn-agent-browser/`（权限 `0700`），运行日志 `bridge.log` 权限为 `0600`；卸载时默认保留，可在卸载向导选择删除。
  - 本机已授权用户共享默认浏览器环境；远程令牌默认新建独立环境（复用同一环境会共享登录态）。

## 使用说明

1. **安装与校验**：从 [v1.2.43-rc.1 预发布页面](https://github.com/Lwn666/fn-agent-browser/releases/tag/v1.2.43-rc.1) 下载 `.fpk` 与 `.sha256` 文件，核验一致性后在应用中心手动安装（依赖 `nodejs_v22` 会自动安装）：
   ```bash
   sha256sum -c fn-agent-browser-1.2.43-unsigned-debug.fpk.sha256
   ```
2. **初始配置**：以管理员身份打开「Agent 浏览器」，先阅读帮助中的隐私说明与用户协议草案；在「设置 → 授权」中勾选允许运行本机命令行的专用 NAS 用户。
3. **远程接入（可选）**：在「设置 → 令牌」中为每个 Agent 单独创建令牌（默认新建环境，避免意外共享登录态），建议仅在局域网或加密隧道内使用，用完及时吊销。
4. **接管与文件传输**：在任务卡片中点击「接管」即可操作网页；确需上传或下载文件时，再分别开启对应接管文件开关，并在涉及个人信息、付款或提交文件前人工核对。
5. **升级与备份**：升级前请备份应用数据并结束进行中的任务；重启后进行中的任务空间会清空。

## 界面预览说明

`Preview/` 目录包含 6 张 `1.2.43` 界面预览图（按 `fnpack.json` 的 `preview_urls` 顺序展示）：

- `Preview/1.png`：桌面端 AI 接管与实时浏览（1280×720）
- `Preview/2.png`：手机端模拟视口 AI 接管与工具栏（375×812）
- `Preview/3.png`：手机端模拟视口快捷访问首页与最近访问（375×812）
- `Preview/4.png`：桌面端文件上传与下载管理（1280×720）
- `Preview/5.png`：桌面端历史记录管理（1280×720，无临时提示遮挡）
- `Preview/6.png`：手机端模拟视口文件上传与下载管理（375×812）

> 预览图均为 1.2.43 真实前端代码（`web/index.html`）在无头 Chromium 中的离线渲染结果，使用完全脱敏的虚构数据（示例用户、示例环境、`example.org` / `example.com`、`dataset-sample.zip` / `report-sample.pdf` 等），不含真实令牌、UID、路径、IP、账号或登录态；手机端图片为 `375×812` 模拟视口截图，并非飞牛真机实拍。

## 1.2.43 候选版本更新摘要

- 帮助中新增用户协议草案，完善隐私说明、账号共享与重装恢复规则。
- 安装向导补充授权、默认环境共享与重装提示。
- 限制运行日志 `bridge.log` 访问权限为 `0600`，修复旧看门狗进程号失效后可能误停其他进程的问题。
- 增加离线第三方许可声明，严格区分本地未签名调试包与正式签名包。

## 安全与许可声明

- 本应用在飞牛 NAS 本地运行，未设置运营方遥测；但已授权的 Agent 可读取页面内容、截图并操作已登录账号，相关数据可能由你配置的 Agent 转发至第三方服务，请仅授权可信调用方。
- 同一浏览器环境共享网站登录态，请勿在敏感账户间复用同一环境。
- 应用自身代码以 MIT 许可发布；内嵌的 `ego-lite` 与 `Acorn` 为 MIT 许可并随包附带声明；Google Chrome for Testing 二进制与 `@trimjs/web-app` SDK 的再分发许可仍待正式确认。

## 问题反馈

- 应用问题反馈：[Lwn666/fn-agent-browser Issues](https://github.com/Lwn666/fn-agent-browser/issues)
- 应用源索引问题：[Lwn666/FnDepot Issues](https://github.com/Lwn666/FnDepot/issues)
- 提报问题时请仅提交脱敏信息，切勿附带令牌、Cookie、私钥或真实登录态数据。
