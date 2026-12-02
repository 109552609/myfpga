# Open-source FPGA flow: Icarus Verilog (sim) -> Yosys (synth) -> nextpnr (P&R) -> icepack (bitstream)
# 开源 FPGA 流程：Icarus Verilog（仿真）-> Yosys（综合）-> nextpnr（布局布线）-> icepack（生成 bitstream）

# Target device and board. Override on the command line, e.g. make bit DEVICE=hx8k PACKAGE=ct256.
# 目标芯片与封装。可在命令行覆盖，例如 make bit DEVICE=hx8k PACKAGE=ct256。

DEVICE   ?= hx1k
PACKAGE  ?= tq144
FREQ_MHZ ?= 12
TOP      ?= icestick_top
PCF      ?= constraints/icestick.pcf

BUILD      := build
DESIGN_SRC := src/blink.v src/icestick_top.v
SIM_SRC    := src/blink.v sim/blink_tb.v

.DEFAULT_GOAL := all
.PHONY: all sim lint synth pnr bit wave prog clean vhdl vhdl-wave mismatch mismatch-real mismatch-slow

all: sim bit

$(BUILD):
	@mkdir -p $(BUILD)

# --- simulation -------------------------------------------------------------
# --- 仿真：编译 testbench，然后用 vvp 运行 -------------------------------------
# The recipe below is the actual "run": iverilog compiles, vvp executes.
# 下面两行就是真正的"运行"：iverilog 负责编译，vvp 负责执行。
sim: | $(BUILD)
	iverilog -g2012 -Wall -o $(BUILD)/blink_sim $(SIM_SRC)
	vvp $(BUILD)/blink_sim

wave: $(BUILD)/blink.vcd
	@if [ -n "$$DISPLAY" ]; then gtkwave $(BUILD)/blink.vcd & \
	else python3 sim/vcd2txt.py $(BUILD)/blink.vcd clk,rst_n,led; fi

# --- clock mismatch demo ----------------------------------------------------
# --- 时钟参数写错会怎样：设计仍写 CLK_HZ=12 MHz，测试平台按 50 MHz 驱动 --------
# 参数是设计者对环境的声明；仿真里改时钟周期就能复现"写错"的后果。
# The DUT keeps believing CLK_HZ=12 MHz while the testbench drives 50 MHz.
MISMATCH_SRC := src/blink.v sim/blink_clk_mismatch_tb.v

mismatch: | $(BUILD)
	iverilog -g2012 -o $(BUILD)/mismatch $(MISMATCH_SRC)
	vvp $(BUILD)/mismatch

# Real frequencies: 12 million clocks, a few seconds of wall time.
# 真实频率版本：要跑 1200 万个时钟周期，耗时几秒。
mismatch-real: | $(BUILD)
	iverilog -g2012 -o $(BUILD)/mismatch_real -Pblink_clk_mismatch_tb.SCALE=1 $(MISMATCH_SRC)
	vvp $(BUILD)/mismatch_real

# Reverse mistake: wrote 50 MHz, board is actually 12 MHz.
# 反向错误：写的是 50 MHz，板子其实是 12 MHz。
mismatch-slow: | $(BUILD)
	iverilog -g2012 -o $(BUILD)/mismatch_slow -Pblink_clk_mismatch_tb.SWAP=1 $(MISMATCH_SRC)
	vvp $(BUILD)/mismatch_slow

# --- static checks ----------------------------------------------------------
# --- 静态检查：只分析代码，不执行 ---------------------------------------------
lint:
	verilator --lint-only -Wall --top-module $(TOP) $(DESIGN_SRC)

# --- implementation ---------------------------------------------------------
# --- 实现阶段：综合 -> 布局布线 -> 打包成 bitstream ----------------------------
synth: $(BUILD)/blink.json
pnr:   $(BUILD)/blink.asc
bit:   $(BUILD)/blink.bin

$(BUILD)/blink.json: $(DESIGN_SRC) | $(BUILD)
	yosys -q -p "read_verilog $(DESIGN_SRC); synth_ice40 -top $(TOP) -json $@"

$(BUILD)/blink.asc: $(BUILD)/blink.json $(PCF)
	nextpnr-ice40 --$(DEVICE) --package $(PACKAGE) --freq $(FREQ_MHZ) \
		--json $(BUILD)/blink.json --pcf $(PCF) --asc $@ --report $(BUILD)/blink.rpt

$(BUILD)/blink.bin: $(BUILD)/blink.asc
	icepack $(BUILD)/blink.asc $@
	@ls -l $@

prog: $(BUILD)/blink.bin
	iceprog $<

# --- VHDL side --------------------------------------------------------------
# --- VHDL 部分：同一个闪烁设计用 GHDL 再跑一遍，方便对照两种语言 ----------------
vhdl:
	$(MAKE) -C vhdl sim

vhdl-wave:
	$(MAKE) -C vhdl wave

clean:
	-$(MAKE) -C vhdl clean
	rm -rf $(BUILD)
