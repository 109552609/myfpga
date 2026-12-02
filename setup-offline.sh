#!/bin/sh
# Install the FPGA toolchain on a machine with no internet access.
# 在无法联网的机器上安装 FPGA 工具链。
#
# It builds a local apt repository out of vendor/debs/*.deb and installs from it,
# so apt still resolves dependencies and never downgrades an already-newer package.
# 它用 vendor/debs/*.deb 生成一个本地 apt 仓库，再从该仓库安装；
# 这样 apt 仍会自己解依赖，也不会把系统里更新的包降级。
#
# The debs are Debian 13 (trixie) amd64. See REPRODUCE.md before using another distro.
# 这些 deb 是 Debian 13 (trixie) amd64 的；换发行版前先看 REPRODUCE.md。
set -eu

ROOT=$(cd "$(dirname "$0")" && pwd)
DEBDIR="$ROOT/vendor/debs"
LIST=/tmp/fpga-local.list
APT_OPTS="-o Dir::Etc::sourcelist=$LIST -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0"

if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi

if ! ls "$DEBDIR"/*.deb >/dev/null 2>&1; then
    cat >&2 <<EOF
离线依赖包不存在: $DEBDIR/*.deb

先在一台能上网的机器上执行:
    ./tools/fetch-deps.sh
它会下载依赖包并解压到 vendor/debs/, 然后把整个目录拷贝到本机再运行本脚本。
EOF
    exit 1
fi

echo "== 1/3 生成本地 apt 仓库索引 =="
( cd "$DEBDIR" && rm -f Packages Packages.gz && : > Packages
  for d in *.deb; do
      dpkg-deb -f "$d"
      echo "Filename: ./$d"
      echo "Size: $(stat -c %s "$d")"
      echo "SHA256: $(sha256sum "$d" | cut -d' ' -f1)"
      echo
  done > Packages
  gzip -kf Packages )
echo "   $(ls "$DEBDIR"/*.deb | wc -l) 个包, 索引已生成"

echo "== 2/3 从本地仓库安装 =="
echo "deb [trusted=yes] file://$DEBDIR ./" > "$LIST"
$SUDO apt-get $APT_OPTS update
$SUDO apt-get $APT_OPTS install -y --no-install-recommends \
    yosys iverilog nextpnr-ice40 fpga-icestorm fpga-icestorm-chipdb verilator gcc-riscv64-unknown-elf \
    ghdl ghdl-mcode make python3

# Debian's yosys package omits yosys-config, which several upstream projects call.
# Debian 的 yosys 包没有 yosys-config，但好几个上游工程会调用它，这里补一个。
if ! command -v yosys-config >/dev/null 2>&1; then
    $SUDO tee /usr/local/bin/yosys-config >/dev/null <<'YOSYS_CONFIG'
#!/bin/sh
case "$1" in
  --datdir)   echo /usr/share/yosys ;;
  --datdir/*) echo "/usr/share/yosys/${1#--datdir/}" ;;
  --bindir)   echo /usr/bin ;;
  --version)  yosys -V ;;
  *)          echo "yosys-config: unsupported option: $1" >&2; exit 1 ;;
esac
YOSYS_CONFIG
    $SUDO chmod +x /usr/local/bin/yosys-config
fi

echo "== 3/3 验证 =="
yosys -V
iverilog -V 2>&1 | head -n 1 || true
nextpnr-ice40 --version 2>&1 | head -n 1 || true
verilator --version || true
riscv64-unknown-elf-gcc --version | head -n 1 || true
echo
echo "完成。下一步: ./run-all.sh"
