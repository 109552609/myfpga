# myfpga

A minimal FPGA development environment built on the open-source toolchain, plus
one small design that runs end to end: simulate, synthesize, place & route,
and produce a real bitstream.

The demo target is the **iCEstick** (Lattice iCE40-HX1K-TQ144), but the same
flow works for any iCE40 board by swapping the `.pcf` pin constraints.

## Toolchain

| Tool | Role | Version |
| --- | --- | --- |
| Icarus Verilog (`iverilog`/`vvp`) | simulation | 12.0 |
| Verilator | lint | 5.032 |
| Yosys | synthesis | 0.52 |
| nextpnr-ice40 | place & route | 0.7 |
| Project IceStorm (`icepack`, `iceprog`) | bitstream pack / program | - |
| GTKWave | waveform viewer | 3.3 |

Install on Debian/Ubuntu:

```sh
sudo apt install yosys iverilog gtkwave nextpnr-ice40 fpga-icestorm verilator
```

Or restore the whole environment in one shot (also installs the RISC-V cross
compiler and a `yosys-config` shim that upstream projects expect):

```sh
./setup.sh
```

## Layout

```
src/blink.v          LED blinker (parameterized clock divider)
src/icestick_top.v   board wrapper: pins the design to a real device
sim/blink_tb.v       self-checking testbench
sim/vcd2txt.py       ASCII waveform renderer for headless machines
constraints/         pin constraints (.pcf)
build/              generated output (git-ignored)
```

## Usage

```sh
make            # simulate + build bitstream
make sim        # run the testbench, exits non-zero on failure
make wave       # view build/blink.vcd (GTKWave, or ASCII if no DISPLAY)
make lint       # Verilator lint
make synth      # Yosys -> build/blink.json
make pnr        # nextpnr -> build/blink.asc + build/blink.rpt
make bit        # icepack -> build/blink.bin
make prog       # flash the bitstream over USB (needs iceprog + board)
make clean
```

Simulation output:

```
[40000] led -> 1
[60000] led -> 0
...
PASS: 20 toggles in 40 clocks (half period 2 clocks)
```

Implementation summary (from `build/blink.rpt`):

```
ICESTORM_LC: 68 / 1280
SB_IO:        2 / 112
Max frequency for clk: 122.56 MHz (PASS at 12.00 MHz)
```

## Design

`blink` toggles an LED once every `CLK_HZ / (2 * BLINK_HZ)` clock cycles.
On the iCEstick the 12 MHz oscillator is on pin 21 and LED D1 on pin 99; the
board has no reset button, so `icestick_top` ties `rst_n` high and relies on
iCE40 registers powering up at 0.

The testbench shrinks the parameters (`CLK_HZ=16`, `BLINK_HZ=4`) so a full
toggle period fits in a few dozen simulation cycles, then checks the number of
toggles against the expected value.

## Porting to another board

1. Add `constraints/<board>.pcf` with your clock and LED pins.
2. Override the Makefile variables:

```sh
make bit PCF=constraints/myboard.pcf TOP=my_top DEVICE=hx8k PACKAGE=ct256 FREQ_MHZ=100
```
