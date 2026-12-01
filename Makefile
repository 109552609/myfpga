# Open-source FPGA flow: Icarus Verilog (sim) -> Yosys (synth) -> nextpnr (P&R) -> icepack (bitstream)

DEVICE   ?= hx1k
PACKAGE  ?= tq144
FREQ_MHZ ?= 12
TOP      ?= icestick_top
PCF      ?= constraints/icestick.pcf

BUILD      := build
DESIGN_SRC := src/blink.v src/icestick_top.v
SIM_SRC    := src/blink.v sim/blink_tb.v

.DEFAULT_GOAL := all
.PHONY: all sim lint synth pnr bit wave prog clean

all: sim bit

$(BUILD):
	@mkdir -p $(BUILD)

# --- simulation -------------------------------------------------------------
sim: | $(BUILD)
	iverilog -g2012 -Wall -o $(BUILD)/blink_sim $(SIM_SRC)
	vvp $(BUILD)/blink_sim

wave: $(BUILD)/blink.vcd
	@if [ -n "$$DISPLAY" ]; then gtkwave $(BUILD)/blink.vcd & \
	else python3 sim/vcd2txt.py $(BUILD)/blink.vcd clk,rst_n,led; fi

# --- static checks ----------------------------------------------------------
lint:
	verilator --lint-only -Wall --top-module $(TOP) $(DESIGN_SRC)

# --- implementation ---------------------------------------------------------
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

clean:
	rm -rf $(BUILD)
