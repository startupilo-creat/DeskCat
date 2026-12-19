#!/bin/bash
# DeskCat 0.4.0 | macOS 13+ | Universal | Run as your own account.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
umask 077
version=0.4.0
asset=DeskCat-macOS-universal.zip
url="https://github.com/startupilo-creat/DeskCat/releases/download/v$version/$asset"
expected=2f76af379f83c796aa35f0e59eb4b4233a26a9e63f27db2c8dd2a1bd6f0d184d
fail(){ printf '同桌猫 · %s\n' "$*" >&2; exit 1; }
mode=install
localzip=''
while [ "$#" -gt 0 ]; do
    case "$1" in
        --check) mode=check ;;
        --no-open) mode=copy ;;
        --file) [ "$#" -ge 2 ] && [ -f "$2" ] || fail "找不到指定的 ZIP"; localzip="$2"; shift ;;
        --help) echo "bash install.sh [--check | --no-open] [--file ZIP]"; exit 0 ;;
        *) fail "不支持的参数 $1" ;;
    esac
    shift
done
[ "$(uname -s)" = Darwin ] || fail "这是 Mac 安装脚本。在 Windows 上请使用 DeskCat-Windows.zip。"
case "$(uname -m)" in arm64|x86_64) ;; *) fail "需要 Apple 芯片或 Intel Mac。" ;; esac
os=$(sw_vers -productVersion)
[ "${os%%.*}" -ge 13 ] || fail "需要 macOS 13 或更高版本。"
[ "$(id -u)" != 0 ] || fail "请用普通用户运行，无需 sudo。"
[ -n "${HOME:-}" ] && [ "$HOME" != / ] && [ -d "$HOME" ] || fail "找不到当前用户的主目录。"
cache=$(mktemp -d "${TMPDIR:-/tmp}/deskcat.XXXXXXXX")
stage=''
cleanup() {
    if [ -n "$stage" ]; then rm -rf -- "$stage"; fi
    rm -rf -- "$cache"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
if [ -n "$localzip" ]; then
    cp -- "$localzip" "$cache/$asset"
else
    echo "正在从 GitHub 下载同桌猫 $version …"
    /usr/bin/curl -q -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 120 --retry 2 "$url" -o "$cache/$asset" || fail "下载失败。请检查 GitHub 连接后重试。"
fi
hash=$(shasum -a 256 < "$cache/$asset")
[ "${hash%% *}" = "$expected" ] || fail "ZIP 校验未通过，已停止。"
ditto -x -k "$cache/$asset" "$cache/expanded"
name=同桌猫.app
sourceApp="$cache/expanded/$name"
verify(){
    local app="$1"
    [ ! -L "$app" ] && [ -x "$app/Contents/MacOS/DeskCat" ] || fail "应用包不完整。"
    [ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" = top.startupilot.deskcat.preview ] || fail "应用标识不匹配。"
    [ "$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")" = "$version" ] || fail "版本不匹配。"
    codesign --verify --strict --deep "$app" || fail "应用签名完整性校验失败。"
}
verify "$sourceApp"
echo "同桌猫 $version 已通过 SHA-256 和本地签名完整性检查。本体验版未经 Apple 公证。"
if [ "$mode" = check ]; then echo "仅校验，未安装。"; exit 0; fi
dir="$HOME/Applications"
dest="$dir/$name"
[ ! -L "$dir" ] || fail "用户应用程序目录是符号链接，请手动安装。"
# A prior /Applications install is never replaced or duplicated.
if [ ! -e "$dest" ] && [ ! -L "$dest" ] && [ -e "/Applications/$name" ]; then
    dest="/Applications/$name"
fi
if [ -e "$dest" ] || [ -L "$dest" ]; then
    [ ! -L "$dest" ] && [ -d "$dest" ] && diff -qr "$sourceApp" "$dest" >/dev/null || fail "已存在不同的 $dest 。请退出并备份旧版后手动更新，未覆盖已有内容。"
    verify "$dest"
    echo "同一版本已存在 · $dest"
else
    mkdir -p "$dir"
    stage=$(mktemp -d "$dir/.deskcat.XXXXXXXX")
    ditto "$sourceApp" "$stage/$name"
    verify "$stage/$name"
    [ ! -e "$dest" ] && [ ! -L "$dest" ] || fail "目标已存在，已取消。"
    mv -n "$stage/$name" "$dest"
    [ ! -e "$stage/$name" ] || fail "未能移动应用。"
    verify "$dest"
    echo "已安装 · $dest"
fi
if [ "$mode" = install ]; then
    /usr/bin/open "$dest" || fail "启动请求失败，请查看 macOS 提示。无需更改系统安全设置。"
    echo "已发起打开请求。请查看菜单栏爪印和桌面右下角，如果系统拦截请停止。"
fi
