#!/bin/sh
# Restore the FPGA toolchain. Needed after a container rebuild: /workspace
# persists but installed packages do not.
set -eu

sudo apt-get update
sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y \
    yosys iverilog gtkwave nextpnr-ice40 fpga-icestorm verilator \
    gcc-riscv64-unknown-elf

# Debian's yosys package omits yosys-config, which several upstream projects call.
if ! command -v yosys-config >/dev/null 2>&1; then
    sudo tee /usr/local/bin/yosys-config >/dev/null <<'YOSYS_CONFIG'
#!/bin/sh
case "$1" in
  --datdir)   echo /usr/share/yosys ;;
  --datdir/*) echo "/usr/share/yosys/${1#--datdir/}" ;;
  --bindir)   echo /usr/bin ;;
  --version)  yosys -V ;;
  *)          echo "yosys-config: unsupported option: $1" >&2; exit 1 ;;
esac
YOSYS_CONFIG
    sudo chmod +x /usr/local/bin/yosys-config
fi

yosys -V
iverilog -V 2>&1 | head -n 1 || true
nextpnr-ice40 --version 2>&1 | head -n 1 || true
verilator --version || true
riscv64-unknown-elf-gcc --version | head -n 1 || true
