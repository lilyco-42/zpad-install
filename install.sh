#!/bin/sh
# ZPad 一键安装脚本（非官方）
# 项目: https://github.com/lilyco-42/zpad-install
# 上游: https://github.com/helloxz/zpad
#
# 用法:
#   curl -fsSL https://raw.githubusercontent.com/lilyco-42/zpad-install/main/install.sh | sh
#   sh install.sh [--version 0.9.0] [--mirror https://ghfast.top] [--uninstall]
set -eu

REPO='helloxz/zpad'
APP_NAME='ZPad'
CMD_NAME='zpad'
BUNDLE_ID='com.xiaoz.zpad'

VERSION="${ZPAD_VERSION:-}"
MIRROR="${ZPAD_MIRROR:-}"
PREFIX="${ZPAD_PREFIX:-$HOME/.local}"
NO_OPEN="${ZPAD_NO_OPEN:-}"
ACTION='install'
VERIFY='yes'

usage() {
	cat <<'EOF'
ZPad 一键安装脚本（非官方）

用法:
  sh install.sh [选项]

选项:
  -v, --version VERSION   安装指定版本，默认最新版（例如 0.9.0 或 v0.9.0）
  -m, --mirror URL        使用 GitHub 加速前缀（例如 https://ghfast.top）
  -p, --prefix DIR        Linux 用户级安装目录，默认 ~/.local
  -u, --uninstall         卸载 ZPad（保留配置与数据）
      --no-verify         跳过 SHA256 校验（不建议）
  -h, --help              显示本帮助

环境变量:
  ZPAD_VERSION / ZPAD_MIRROR / ZPAD_PREFIX / ZPAD_NO_OPEN

示例:
  sh install.sh
  sh install.sh --version 0.9.0
  sh install.sh --mirror https://ghfast.top
  sh install.sh --uninstall
EOF
}

fail() {
	printf 'install.sh: %s\n' "$*" >&2
	exit 1
}

info() {
	printf '%s\n' "$*"
}

warn() {
	printf '警告: %s\n' "$*" >&2
}

while [ $# -gt 0 ]; do
	case "$1" in
	-h | --help)
		usage
		exit 0
		;;
	-u | --uninstall)
		ACTION='uninstall'
		shift
		;;
	-v | --version)
		[ $# -ge 2 ] || fail '--version 需要一个版本号'
		VERSION="$2"
		shift 2
		;;
	--version=*)
		VERSION="${1#*=}"
		shift
		;;
	-m | --mirror)
		[ $# -ge 2 ] || fail '--mirror 需要一个 URL'
		MIRROR="$2"
		shift 2
		;;
	--mirror=*)
		MIRROR="${1#*=}"
		shift
		;;
	-p | --prefix)
		[ $# -ge 2 ] || fail '--prefix 需要一个目录'
		PREFIX="$2"
		shift 2
		;;
	--prefix=*)
		PREFIX="${1#*=}"
		shift
		;;
	--no-verify)
		VERIFY='no'
		shift
		;;
	*)
		fail "未知参数: $1（使用 --help 查看用法）"
		;;
	esac
done

case "$(uname -s)" in
Linux) OS='linux' ;;
Darwin) OS='darwin' ;;
*) fail "不支持的系统: $(uname -s)，仅支持 Linux 和 macOS" ;;
esac

case "$(uname -m)" in
x86_64 | amd64) ARCH='amd64' ;;
arm64 | aarch64) ARCH='arm64' ;;
*) fail "不支持的 CPU 架构: $(uname -m)" ;;
esac

TARGET="$OS-$ARCH"
if [ "$OS" = 'linux' ] && [ "$ARCH" != 'amd64' ]; then
	fail "官方目前只发布 Linux x86_64 安装包，没有 linux-$ARCH"
fi

with_mirror() {
	case "$1" in
	https://github.com/* | https://raw.githubusercontent.com/*)
		if [ -n "$MIRROR" ]; then
			printf '%s/%s' "${MIRROR%/}" "$1"
		else
			printf '%s' "$1"
		fi
		;;
	*)
		printf '%s' "$1"
		;;
	esac
}

fetch_to() {
	url="$(with_mirror "$1")"
	dest="$2"
	if command -v curl >/dev/null 2>&1; then
		curl -fL --retry 3 --connect-timeout 15 --progress-bar -o "$dest" "$url"
	elif command -v wget >/dev/null 2>&1; then
		wget -q --tries=3 --timeout=15 -O "$dest" "$url"
	else
		fail '下载需要 curl 或 wget，请先安装其中一个'
	fi
}

fetch_stdout() {
	url="$(with_mirror "$1")"
	if command -v curl >/dev/null 2>&1; then
		curl -fsSL --retry 3 --connect-timeout 15 "$url"
	elif command -v wget >/dev/null 2>&1; then
		wget -q --tries=3 --timeout=15 -O - "$url"
	else
		fail '下载需要 curl 或 wget，请先安装其中一个'
	fi
}

sha256_file() {
	if command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$1" | awk '{print $1}'
	elif command -v shasum >/dev/null 2>&1; then
		shasum -a 256 "$1" | awk '{print $1}'
	else
		return 1
	fi
}

latest_version() {
	fetch_stdout "https://github.com/$REPO/releases/latest/download/update-$TARGET.json" >"$1" ||
		fail '无法获取版本信息，请检查网络（国内可尝试 --mirror）'
	sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | head -n 1
}

uninstall() {
	case "$OS" in
	linux)
		app_dir="$PREFIX/zpad.app"
		bin_link="$PREFIX/bin/$CMD_NAME"
		data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
		desktop_file="$data_home/applications/zpad.desktop"
		mime_file="$data_home/mime/packages/zpad.xml"
		[ -d "$app_dir" ] || fail "ZPad 未安装在 $app_dir"
		if [ -L "$bin_link" ] && [ "$(readlink "$bin_link")" = "$app_dir/zpad" ]; then
			rm -f "$bin_link"
		fi
		if [ -f "$desktop_file" ] && grep -qF "$app_dir/" "$desktop_file"; then
			rm -f "$desktop_file"
		fi
		if [ -f "$mime_file" ] && grep -qF "$app_dir/" "$mime_file"; then
			rm -f "$mime_file"
		fi
		rm -rf "$app_dir"
		update_databases
		info "已卸载 ZPad，配置与数据仍保留"
		;;
	darwin)
		for dir in '/Applications' "$HOME/Applications"; do
			app="$dir/$APP_NAME.app"
			[ -d "$app" ] || continue
			id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist" 2>/dev/null || true)"
			if [ "$id" = "$BUNDLE_ID" ]; then
				rm -rf "$app"
				info "已从 $app 卸载 ZPad，配置与数据仍保留"
				return
			fi
		done
		fail '未找到已安装的 ZPad.app'
		;;
	esac
}

update_databases() {
	data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
	if command -v update-desktop-database >/dev/null 2>&1; then
		update-desktop-database "$data_home/applications" >/dev/null 2>&1 || true
	fi
	if command -v update-mime-database >/dev/null 2>&1 && [ -d "$data_home/mime" ]; then
		update-mime-database "$data_home/mime" >/dev/null 2>&1 || true
	fi
}

install_linux() {
	case "$PREFIX" in
	*'|'*) fail "安装目录不能包含 | 字符: $PREFIX" ;;
	esac
	app_dir="$PREFIX/zpad.app"
	bin_dir="$PREFIX/bin"
	data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
	desktop_file="$data_home/applications/zpad.desktop"
	staging="$PREFIX/.zpad.app.install.$$"

	mkdir -p "$PREFIX"
	rm -rf "$staging"
	mkdir -p "$staging"

	if tar -tzf "$1" | grep -Eq '(^/|(^|/)\.\.(/|$))'; then
		fail '安装包包含非法路径，已中止'
	fi
	tar -xzf "$1" -C "$staging" || fail '解压安装包失败'
	[ -f "$staging/zpad" ] && [ -x "$staging/zpad" ] || fail '安装包内容不正确：缺少 zpad 可执行文件'

	rm -rf "$app_dir"
	mv "$staging" "$app_dir" || fail "无法安装到 $app_dir"

	mkdir -p "$bin_dir"
	if [ -e "$bin_dir/$CMD_NAME" ] || [ -L "$bin_dir/$CMD_NAME" ]; then
		if [ "$(readlink "$bin_dir/$CMD_NAME" 2>/dev/null || true)" = "$app_dir/$CMD_NAME" ]; then
			ln -sf "$app_dir/$CMD_NAME" "$bin_dir/$CMD_NAME"
		else
			warn "$bin_dir/$CMD_NAME 已存在且不是 ZPad 的链接，未覆盖"
		fi
	else
		ln -sf "$app_dir/$CMD_NAME" "$bin_dir/$CMD_NAME"
	fi

	mkdir -p "$data_home/applications"
	if [ -f "$app_dir/zpad.desktop" ]; then
		sed -e "s|^Exec=.*|Exec=\"$app_dir/zpad\" %U|" \
			-e "s|^Icon=.*|Icon=$app_dir/zpad.png|" \
			"$app_dir/zpad.desktop" >"$desktop_file"
	fi
	update_databases

	info "已安装 ZPad $VERSION 到 $app_dir"
	if [ -x "$bin_dir/$CMD_NAME" ]; then
		info "启动命令: $bin_dir/$CMD_NAME"
	fi
	case ":$PATH:" in
	*":$bin_dir:"*) ;;
	*) info "提示: 将 $bin_dir 加入 PATH 后可直接运行 $CMD_NAME" ;;
	esac
	info '可从应用菜单打开 ZPad，或运行 zpad'
}

install_macos() {
	mkdir -p "$WORK/app"
	tar -xzf "$1" -C "$WORK/app" || fail '解压安装包失败'
	src_app="$WORK/app/$APP_NAME.app"
	[ -d "$src_app/Contents/MacOS" ] || fail '安装包内容不正确：缺少 ZPad.app'
	id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$src_app/Contents/Info.plist" 2>/dev/null || true)"
	[ "$id" = "$BUNDLE_ID" ] || fail "安装包不是 ZPad（Bundle ID: $id）"

	if [ -w '/Applications' ]; then
		dest_dir='/Applications'
	else
		dest_dir="$HOME/Applications"
	fi
	mkdir -p "$dest_dir"
	dest_app="$dest_dir/$APP_NAME.app"
	if [ -e "$dest_app" ]; then
		old_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest_app/Contents/Info.plist" 2>/dev/null || true)"
		[ "$old_id" = "$BUNDLE_ID" ] || fail "$dest_app 是其他应用，未覆盖"
		rm -rf "$dest_app"
	fi
	mv "$src_app" "$dest_app" || fail "无法安装到 $dest_app"

	info "已安装 ZPad $VERSION 到 $dest_app"
	if [ -z "$NO_OPEN" ]; then
		open "$dest_app" >/dev/null 2>&1 || warn "无法自动打开 ZPad"
	fi
}

main() {
	[ "$OS" = 'linux' ] || [ "$OS" = 'darwin' ] || fail '不支持的系统'

	if [ "$ACTION" = 'uninstall' ]; then
		uninstall
		return
	fi

	WORK="$(mktemp -d "${TMPDIR:-/tmp}/zpad-install.XXXXXX")"
	trap 'rm -rf "$WORK"' EXIT HUP INT TERM

	if [ -z "$VERSION" ]; then
		VERSION="$(latest_version "$WORK/update.json")"
		[ -n "$VERSION" ] || fail '无法解析最新版本号'
	else
		VERSION="${VERSION#v}"
	fi
	case "$VERSION" in
	[0-9]*.[0-9]*.[0-9]*) ;;
	*) fail "版本号格式不正确: $VERSION" ;;
	esac

	archive="zpad-$VERSION-$TARGET.tar.gz"
	base="https://github.com/$REPO/releases/download/v$VERSION"
	info "正在下载 ZPad $VERSION ($TARGET)"
	fetch_to "$base/$archive" "$WORK/$archive" || fail "下载失败: $base/$archive"

	if [ "$VERIFY" = 'yes' ]; then
		if fetch_to "$base/SHA256SUMS" "$WORK/SHA256SUMS" 2>/dev/null; then
			expected="$(awk -v f="$archive" '$2 == f {print $1}' "$WORK/SHA256SUMS" | head -n 1)"
			if [ -n "$expected" ]; then
				actual="$(sha256_file "$WORK/$archive")" || fail '系统缺少 sha256sum/shasum，无法校验'
				if [ "$expected" != "$actual" ]; then
					fail "SHA256 校验失败: 期望 $expected，实际 $actual"
				fi
				info 'SHA256 校验通过'
			else
				warn 'SHA256SUMS 中没有该文件，跳过校验'
			fi
		else
			warn '无法下载 SHA256SUMS，跳过校验'
		fi
	fi

	case "$OS" in
	linux) install_linux "$WORK/$archive" ;;
	darwin) install_macos "$WORK/$archive" ;;
	esac
}

main "$@"
