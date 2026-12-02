#!/bin/sh
# Install every bundled .vsix into a local VS Code / code-server.
# 把本目录下所有 .vsix 装进本机的 VS Code 或 code-server。
#
# Usage / 用法:
#   ./install-extensions.sh                 # 自动找 code 或 code-server
#   ./install-extensions.sh /path/to/code-server --user-data-dir ~/.local/share/code-server
#   ./install-extensions.sh --list          # 只看有哪些包，不安装
set -u

DIR=$(cd "$(dirname "$0")" && pwd)

if [ "${1:-}" = "--list" ]; then
    for f in "$DIR"/*.vsix; do
        printf '%-46s %s\n' "$(basename "$f")" "$(du -h "$f" | cut -f1)"
    done
    exit 0
fi

if [ $# -gt 0 ]; then
    CLI=$1
    shift
else
    for c in code code-server codium; do
        if command -v "$c" >/dev/null 2>&1; then CLI=$c; break; fi
    done
    CLI=${CLI:-}
fi

if [ -z "$CLI" ] || ! command -v "$CLI" >/dev/null 2>&1; then
    echo "没找到 code / code-server 命令。" >&2
    echo "VSCode 图形界面里可以用：扩展面板 -> ... -> Install from VSIX..." >&2
    exit 1
fi

echo "使用: $CLI $*"
rc=0
for f in "$DIR"/*.vsix; do
    name=$(basename "$f")
    printf '%-46s ' "$name"
    if "$CLI" --install-extension "$f" "$@" >/tmp/vsix-install.log 2>&1; then
        echo "OK"
    else
        echo "失败 (见 /tmp/vsix-install.log)"
        rc=1
    fi
done

echo
echo "装完请在编辑器里执行: 命令面板 -> Developer: Reload Window"
exit $rc
