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

## Third-party projects tried (kept outside this repo)

Cloned to `/workspace/project/fpga-projects`, not tracked here:

| Project | Result |
| --- | --- |
| `YosysHQ/picorv32` | `make test_ez` and full `make test` pass. Full test needs `gcc-riscv64-unknown-elf` and `TOOLCHAIN_PREFIX=riscv64-unknown-elf-` |
| `picorv32/picosoc` | SoC simulation (`make hx8ksim`) and HX8K bitstream (`make hx8kdemo.bin`) OK; needs the `yosys-config` shim from `setup.sh` |
| `Obijuan/open-fpga-verilog-tutorial` | `ICESTICK/T03-inv` builds after porting `arachne-pnr` to `nextpnr-ice40` and deleting the duplicate `wire` declarations that iverilog 12 rejects |
| `BrunoLevy/learn-fpga` (FemtoRV) | `make ICESTICK.synth` overflows the HX1K (1303 > 1280 LC); `make ICEBREAKER.synth` fits (17.9 MHz) |

Note: `build/` artifacts in those projects are large; `make clean` there before
copying the workspace around.
