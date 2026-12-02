#!/bin/sh
# Download the offline dependency bundle on a machine that has internet access,
# then unpack it into vendor/debs/ so setup-offline.sh can use it.
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
DEBDIR="$ROOT/vendor/debs"
URL=${FPGA_DEPS_URL:-https://github.com/109552609/myfpga/releases/download/offline-deps-v1/fpga-offline-deps-debian13-amd64.tar.gz}
TARBALL=${FPGA_DEPS_TARBALL:-/tmp/fpga-offline-deps-debian13-amd64.tar.gz}

if [ -d "$DEBDIR" ] && ls "$DEBDIR"/*.deb >/dev/null 2>&1; then
    echo "vendor/debs 已存在, 跳过下载"
    exit 0
fi

if [ -f "$TARBALL" ]; then
    echo "使用本地压缩包: $TARBALL"
else
    echo "下载 $URL"
    if command -v curl >/dev/null 2>&1; then
        curl -fL --retry 3 -o "$TARBALL" "$URL"
    else
        wget -O "$TARBALL" "$URL"
    fi
fi

echo "解压到 $DEBDIR"
mkdir -p "$DEBDIR"
tar -xzf "$TARBALL" -C "$DEBDIR" --strip-components=1
echo "完成: $(ls "$DEBDIR"/*.deb | wc -l) 个包, $(du -sh "$DEBDIR" | cut -f1)"
