# Repository notes

Open-source FPGA flow, no vendor tools. Target board: iCEstick (iCE40-HX1K-TQ144).

## Commands

- `make` – simulation + bitstream (default goal)
- `make sim` – Icarus Verilog testbench, exits non-zero on failure
- `make wave` – GTKWave when `$DISPLAY` is set, else `sim/vcd2txt.py` (headless)
- `make lint` – Verilator
- `make bit` – Yosys -> nextpnr-ice40 -> icepack, output in `build/`

## Gotchas

- The iCEstick 12 MHz oscillator is pin **21**, not 35 (35 is PLLGND). LED D1 is
  pin 99, LEDs D1..D5 are 99/98/97/96/95.
- nextpnr `.pcf` pin names for `tq144` are plain package numbers, and only bonded
  IO pins exist; an unknown name fails with "package does not have a pin named".
- nextpnr `--freq` is what produces the timing check; the JSON report in
  `build/blink.rpt` holds `fmax` and `utilization`.
- This container is headless, so GTKWave cannot open a window; use `make wave`
  or read `build/blink.vcd` elsewhere.
