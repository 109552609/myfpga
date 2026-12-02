# VHDL side of this repo: GHDL analysis, elaboration, simulation.
# 仓库的 VHDL 部分：用 GHDL 做分析、细化、仿真。
#
# GHDL = the open-source VHDL compiler/simulator (Debian package `ghdl`).
# GHDL = 开源的 VHDL 编译器/仿真器（Debian 包名 `ghdl`）。

GHDL ?= ghdl
STD  ?= 08
VCD  ?= blink_tb.vcd

.PHONY: sim wave clean

# -a analysis, -e elaborate, -r run. --assert-level=error makes a failed
# assert abort with a non-zero exit code, so `make sim` fails loudly.
# -a 分析，-e 细化，-r 运行。--assert-level=error 让断言失败时返回非零退出码，
# 这样 `make sim` 会明确报错，而不是静默通过。
sim:
	$(GHDL) -a --std=$(STD) blink.vhd blink_tb.vhd
	$(GHDL) -e --std=$(STD) blink_tb
	$(GHDL) -r --std=$(STD) blink_tb --assert-level=error

# Same trick as the Verilog side: dump VCD, then show it in GTKWave when a
# display exists, otherwise fall back to the ASCII renderer.
# 和 Verilog 那边一样：先导出 VCD，有显示器就开 GTKWave，否则退化成 ASCII 波形。
wave: sim
	$(GHDL) -r --std=$(STD) blink_tb --vcd=$(VCD) --stop-time=600ns
	@if [ -n "$$DISPLAY" ]; then gtkwave $(VCD) & \
	else python3 ../sim/vcd2txt.py $(VCD) clk,rst_n,led; fi

clean:
	-$(GHDL) --clean
	rm -f $(VCD) work-obj08.cf blink_tb
