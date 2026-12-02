# ZPad 一键安装脚本（非官方）

[![CI](https://github.com/lilyco-42/zpad-install/actions/workflows/ci.yml/badge.svg)](https://github.com/lilyco-42/zpad-install/actions/workflows/ci.yml)

[ZPad](https://github.com/helloxz/zpad) 是一款基于 [MyGo](https://mygo.run/) 的轻量、原生文本编辑器（Go 绘制 UI、无 WebView）。本仓库提供一键安装脚本，自动完成版本查询、下载、SHA256 校验、用户级安装与桌面菜单集成，无需 root。

> 本仓库是非官方安装脚本，ZPad 本身由 [helloxz](https://github.com/helloxz) 开发并遵循 AGPL-3.0。

## 一键安装

```sh
curl -fsSL https://raw.githubusercontent.com/lilyco-42/zpad-install/main/install.sh | sh
```

国内网络访问 GitHub 较慢时，可走加速镜像：

```sh
curl -fsSL https://raw.githubusercontent.com/lilyco-42/zpad-install/main/install.sh | sh -s -- --mirror https://ghfast.top
```

已安装的用户重复执行上述命令即可升级到最新版。

## 支持平台

| 平台 | 架构 | 安装位置 |
| --- | --- | --- |
| Linux | x86_64 | `~/.local/zpad.app`，命令 `~/.local/bin/zpad` |
| macOS | Intel / Apple Silicon | `/Applications/ZPad.app`（不可写时 `~/Applications`） |

Linux 采用官方 tar.gz 便携包，与官方 `install.sh` 的目录布局一致，因此应用内置的在线更新可正常使用。官方暂未发布 Linux arm64 包。

## 用法

```sh
# 安装最新版
sh install.sh

# 安装指定版本
sh install.sh --version 0.9.0

# 自定义 Linux 安装前缀
sh install.sh --prefix "$HOME/.local"

# 卸载（保留配置和数据）
sh install.sh --uninstall

# 查看帮助
sh install.sh --help
```

### 选项

| 选项 | 说明 |
| --- | --- |
| `-v, --version VERSION` | 指定版本，默认最新版 |
| `-m, --mirror URL` | GitHub 加速前缀，例如 `https://ghfast.top` |
| `-p, --prefix DIR` | Linux 用户级安装目录，默认 `~/.local` |
| `-u, --uninstall` | 卸载 ZPad，保留配置与数据 |
| `--no-verify` | 跳过 SHA256 校验（不建议） |
| `-h, --help` | 显示帮助 |

### 环境变量

`ZPAD_VERSION`、`ZPAD_MIRROR`、`ZPAD_PREFIX`、`ZPAD_NO_OPEN`（macOS 安装后不自动打开）。

## 安装后

- 应用菜单中会出现 ZPad；
- 终端运行 `zpad` 即可启动（确保 `~/.local/bin` 在 `PATH` 中）；
- 应用内的「检查更新」使用官方签名更新源。

## 安全说明

脚本从官方 GitHub Releases 下载安装包，并使用 Release 中的 `SHA256SUMS` 校验文件完整性；安装过程不需要 root 权限。若需要官方 Ed25519 签名验证，可直接使用上游官方脚本：

```sh
curl -fsSL https://github.com/helloxz/zpad/releases/latest/download/install.sh | sh
```

## License

MIT
