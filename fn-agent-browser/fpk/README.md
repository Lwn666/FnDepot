# fn-agent-browser 安装包目录

`fn-agent-browser` 的 `.fpk` 安装包内嵌 Chrome for Testing 运行时，体积约 159.2 MiB（166,893,702 字节），超过 GitHub 单文件 100 MB 限制，因此不在本目录直接提交二进制 `.fpk` 文件。

安装包托管于上游 GitHub Pre-release / Release，并由仓库根目录的 `fnpack.json` 记录 `download_url`、`sha256` 与 `size`：

- 当前测试版（`1.2.43-rc.1`，未签名测试包）：<https://github.com/Lwn666/fn-agent-browser/releases/tag/v1.2.43-rc.1>
