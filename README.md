# Lwn666 飞牛应用源（FnDepot V2）

这是一个遵循 [EWEDLCM/FnDepot V2 规范](https://github.com/EWEDLCM/FnDepot) 的飞牛 fnOS 第三方应用源，收录 [Orca for fnOS](https://github.com/Lwn666/fn-orca)、[Agent 浏览器（fn-agent-browser）](https://github.com/Lwn666/fn-agent-browser) 等第三方应用。

> 提示：V2 格式索引需要 **FnDepot 客户端 > 0.0.7**。

## 添加应用源

在 FnDepot 客户端的「外部源」管理中添加以下任意一个地址：

- **GitHub 仓库地址（推荐）**：
  ```text
  https://github.com/Lwn666/FnDepot
  ```
- **JSON 直链地址**：
  ```text
  https://raw.githubusercontent.com/Lwn666/FnDepot/main/fnpack.json
  ```

## 当前收录应用

| 应用键名 | 显示名称 | 当前版本 | 架构 | 分类 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `Orca` | Orca | `1.4.341` | `x86` | `编程开发`, `AI赋能` | Orca 远程服务端（orcad）与 Web 控制台，上游仓库 [Lwn666/fn-orca](https://github.com/Lwn666/fn-orca) |
| `fn-agent-browser` | Agent 浏览器 | `1.2.43` | `x86` | `AI赋能`, `系统工具` | 给 AI Agent 用的真实浏览器，支持实时观察与人工接管，上游仓库 [Lwn666/fn-agent-browser](https://github.com/Lwn666/fn-agent-browser) |

> **分类说明**：FnDepot V2 规范仅允许固定分类（`影音娱乐`、`系统工具`、`编程开发`、`AI赋能`、`生活服务`、`智能智控`、`教育学习`、`游戏地带`、`硬件驱动`），使用非规范分类会导致客户端跳过该应用，因此 Orca 使用 `["编程开发", "AI赋能"]`，Agent 浏览器使用 `["AI赋能", "系统工具"]`。
>
> **安装包说明**：
> - Orca 当前 `1.4.341` 指向 [Lwn666/fn-orca v1.4.341 GitHub Release](https://github.com/Lwn666/fn-orca/releases/tag/v1.4.341) 的未签名 `.fpk`（含真实 `sha256` 与 `size` 校验）。
> - Agent 浏览器当前 `1.2.43` 指向 [Lwn666/fn-agent-browser v1.2.43-rc.1 GitHub Pre-release](https://github.com/Lwn666/fn-agent-browser/releases/tag/v1.2.43-rc.1) 的**未签名测试包**（基于 `21ccb98` 的本地候选构建，含真实 `sha256` 与 `size` 校验；待第三方许可确认与正式证书签名后方可提交飞牛应用中心）。该候选包占用 `1.2.43` 版本号（fnOS 版本格式只允许 `x.y.z[-r]`，不能用 SemVer 预发布号；已发布版本按规范不可变），**后续正式签名版将从 `1.2.44` 起发布**，已装 `1.2.43` 的用户届时会正常收到升级提示。

## 目录结构

```text
FnDepot/
├── fnpack.json            # FnDepot V2 根目录索引文件
├── README.md              # 源说明与发布指引
├── scripts/
│   └── publish-fpk.sh     # 发布新版本 FPK 并更新 fnpack.json
├── Orca/
│   ├── ICON_256.PNG       # 应用图标
│   ├── README.md          # 应用详情页 README
│   └── fpk/               # 存放仓库内直传的 .fpk（如使用 Release URL 可为空）
└── fn-agent-browser/
    ├── ICON_256.PNG       # 应用图标（原版方案 A）
    ├── README.md          # 应用详情页 README
    ├── Preview/           # 应用预览截图（示例数据与模拟视口）
    └── fpk/               # 不直传大文件（>100 MB），托管于 GitHub Release
```

## 发布新版本

项目提供 [scripts/publish-fpk.sh](./scripts/publish-fpk.sh) 脚本，用于自动计算 `sha256sum` 与文件字节数 `size`，并原子更新 `fnpack.json` 中对应应用版本与安装包条目（支持自动尝试读取 `.fpk` 内的 `manifest` 元数据）。

### 方式一：将 `.fpk` 复制到仓库 `Orca/fpk/` 目录

```bash
./scripts/publish-fpk.sh /path/to/Orca.fpk --version 1.4.341
```

脚本会将文件复制到 `./Orca/fpk/Orca-1.4.340-x86.fpk`，并将 `download_url` 设为 `./Orca/fpk/Orca-1.4.340-x86.fpk`，同时更新 `sha256`、`size` 和 `updated_at`。

### 方式二：托管在 GitHub Release（推荐大文件使用）

1. 先将 `.fpk` 上传到 [Lwn666/fn-orca Releases](https://github.com/Lwn666/fn-orca/releases)（或本仓库 Release）。
2. 执行脚本并传入 Release 下载链接：

```bash
./scripts/publish-fpk.sh /path/to/Orca-1.4.341-x86.fpk \
  --version 1.4.341 \
  --url https://github.com/Lwn666/fn-orca/releases/download/v1.4.341/Orca-1.4.341-x86.fpk \
  --changelog "更新说明"
```

### 常用选项

```text
-a, --app <appname>        应用键名（默认: Orca）
-v, --version <version>    版本号（默认尝试从 .fpk 内 manifest 或文件名解析）
-p, --platform <arch>      架构键名：x86 | arm | all（默认尝试从 manifest 解析，回退 x86）
-u, --url <download_url>   指定外部 download_url（例如 GitHub Release URL）；
                           未指定时默认复制到 ./<app>/fpk/<app>-<version>-<arch>.fpk
-m, --changelog <text>     版本更新说明（默认优先保留现有 changelog，其次取 manifest）
--os-min-version <ver>     最低系统版本（默认优先取 manifest，其次保留现有值）
-h, --help                 显示帮助信息
```

## 自动同步（GitHub Actions）

[`.github/workflows/sync-orca-release.yml`](./.github/workflows/sync-orca-release.yml) 会定时（每 2 小时）检查 [Lwn666/fn-orca](https://github.com/Lwn666/fn-orca) 的最新正式 Release：

1. 用仓库自带的 `GITHUB_TOKEN` 读取上游 Release（fn-orca 是公开仓库，**无需额外配置 Secret**）；
2. 与 `fnpack.json` 中对应版本的 `sha256` / `size` / `download_url` 比对，一致则跳过；
3. 有新版本时下载 `.fpk`，校验 GitHub 资产 digest 后再跑一遍 `sha256sum -c`；
4. 调用 `scripts/publish-fpk.sh` 写入 `fnpack.json`，同步更新本 README 的版本行，然后提交推送 `main`。

也可以手动触发：Actions → **Sync Orca release** → Run workflow，可填写指定 `tag`（例如 `v1.4.341`）补同步某个版本。

## 校验与提交

```bash
jq empty fnpack.json
bash -n scripts/publish-fpk.sh
git add fnpack.json Orca scripts
git commit -m "chore(Orca): publish 1.4.341"
git push origin main
```

## 问题反馈

- Orca 应用相关问题：[Lwn666/fn-orca Issues](https://github.com/Lwn666/fn-orca/issues)
- Agent 浏览器相关问题：[Lwn666/fn-agent-browser Issues](https://github.com/Lwn666/fn-agent-browser/issues)
- 应用源索引相关问题：[Lwn666/FnDepot Issues](https://github.com/Lwn666/FnDepot/issues)
