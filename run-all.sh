#!/bin/sh
# Run every vendored project end to end and report PASS/FAIL.
# 依次跑完所有工程，最后输出 PASS/FAIL 汇总。
# Expects the toolchain from setup.sh or setup-offline.sh to be installed.
# 前提：已经用 setup.sh 或 setup-offline.sh 装好工具链。
set -u

ROOT=$(cd "$(dirname "$0")" && pwd)
cd "$ROOT" || exit 1

PASS=0
FAIL=0
RESULTS=""

record() {
    RESULTS="$RESULTS
  $1  $2"
    if [ "$1" = "PASS" ]; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); fi
}

log() { echo; echo "=============================================================="; echo "  $*"; echo "=============================================================="; }

# ---------------------------------------------------------------- blink
# 第 1 项：自己的 LED 闪烁设计，仿真 + 静态检查 + 生成 bitstream
log "1/6  myfpga blink  (仿真 + lint + bitstream)"
if make clean >/dev/null 2>&1 && make sim lint bit >/tmp/run_blink.log 2>&1 \
        && grep -q "PASS: .* toggles" /tmp/run_blink.log && [ -f build/blink.bin ]; then
    record PASS "blink         $(grep -o 'PASS: .*' /tmp/run_blink.log)"
else
    record FAIL "blink         见 /tmp/run_blink.log"
fi

# ---------------------------------------------------------------- picorv32
# 第 2 项：RISC-V CPU，跑完整指令测试
log "2/6  picorv32  (RISC-V CPU 完整测试)"
if make -C vendor/picorv32 clean >/dev/null 2>&1 \
        && make -C vendor/picorv32 test TOOLCHAIN_PREFIX=riscv64-unknown-elf- COMPRESSED_ISA= \
           >/tmp/run_picorv32.log 2>&1 \
        && grep -q "ALL TESTS PASSED" /tmp/run_picorv32.log; then
    record PASS "picorv32      $(grep -o 'Instruction counter .... [0-9]*' /tmp/run_picorv32.log)"
else
    record FAIL "picorv32      见 /tmp/run_picorv32.log"
fi

# ---------------------------------------------------------------- picosoc
# 第 3 项：SoC，编译 C 固件、跑整个 SoC 仿真、生成 bitstream
log "3/6  picosoc  (C 固件 + SoC 仿真 + bitstream)"
PICO=vendor/picorv32/picosoc
if make -C $PICO hx8kdemo_fw.hex hx8ksim hx8kdemo.bin CROSS=riscv64-unknown-elf- \
        >/tmp/run_picosoc.log 2>&1 && [ -f $PICO/hx8kdemo.bin ]; then
    record PASS "picosoc       $(grep -o 'ICESTORM_LC: *[0-9]*/ *[0-9]*' /tmp/run_picosoc.log | head -1)"
else
    record FAIL "picosoc       见 /tmp/run_picosoc.log"
fi

# ---------------------------------------------------------------- tutorial
# 第 4 项：教程非门，仿真 + 综合
log "4/6  icestick-t03-inv  (非门, 已是迁移到 nextpnr 的版本)"
TUT=vendor/icestick-t03-inv
if make -C $TUT clean >/dev/null 2>&1 && make -C $TUT sim sint >/tmp/run_tutorial.log 2>&1 \
        && grep -q "FIN de la simulacion" /tmp/run_tutorial.log && [ -f $TUT/inv.bin ]; then
    record PASS "tutorial      非门 3 个 LC"
else
    record FAIL "tutorial      见 /tmp/run_tutorial.log"
fi

# ---------------------------------------------------------------- femtosoc
# 第 5 项：FemtoRV，HX1K 预期装不下，UP5K 应该通过
log "5/6  femtosoc  (iCEstick 预期装不下, iCEBreaker 应通过)"
FEMT=vendor/femtosoc
make -C $FEMT clean >/dev/null 2>&1
if make -C $FEMT ICESTICK.synth >/tmp/run_femtosoc_hx1k.log 2>&1; then
    record FAIL "femtosoc/hx1k 预期溢出但居然成功了, 见 /tmp/run_femtosoc_hx1k.log"
elif grep -q "Failed to expand region" /tmp/run_femtosoc_hx1k.log; then
    record PASS "femtosoc/hx1k 如预期溢出 $(grep -o 'ICESTORM_LC: *[0-9]*/ *[0-9]*' /tmp/run_femtosoc_hx1k.log | head -1)"
else
    record FAIL "femtosoc/hx1k 失败原因不是资源溢出, 见 /tmp/run_femtosoc_hx1k.log"
fi
if make -C $FEMT ICEBREAKER.synth >/tmp/run_femtosoc_up5k.log 2>&1 && [ -f $FEMT/femtosoc.bin ]; then
    record PASS "femtosoc/up5k $(grep -o 'ICESTORM_LC: *[0-9]*/ *[0-9]*' /tmp/run_femtosoc_up5k.log | head -1)"
else
    record FAIL "femtosoc/up5k 见 /tmp/run_femtosoc_up5k.log"
fi

# ---------------------------------------------------------------- vhdl
# 第 6 项：同一个闪烁设计的 VHDL 版本，用 GHDL 跑仿真
log "6/6  vhdl  (GHDL 仿真, 与 Verilog 版对照)"
if make vhdl >/tmp/run_vhdl.log 2>&1 && grep -q "PASS: .* toggles" /tmp/run_vhdl.log; then
    record PASS "vhdl         $(grep -o 'PASS: .*' /tmp/run_vhdl.log | head -1)"
else
    record FAIL "vhdl         见 /tmp/run_vhdl.log"
fi

echo
echo "=============================================================="
echo "  结果"
echo "=============================================================="
echo "$RESULTS"
echo
echo "  通过 $PASS 项, 失败 $FAIL 项"
echo "  各步骤完整日志: /tmp/run_*.log"
[ "$FAIL" -eq 0 ] || exit 1
