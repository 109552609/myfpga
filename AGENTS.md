# Repository notes

Open-source FPGA flow, no vendor tools. Target board: iCEstick (iCE40-HX1K-TQ144).

## Commands

- `make` – simulation + bitstream (default goal)
- `make sim` – Icarus Verilog testbench, exits non-zero on failure
- `make wave` – GTKWave when `$DISPLAY` is set, else `sim/vcd2txt.py` (headless)
- `make lint` – Verilator
- `make bit` – Yosys -> nextpnr-ice40 -> icepack, output in `build/`
- `windows\*.bat` – native Windows flow (no WSL/bash/make): `env.bat` finds an
  OSS CAD Suite install and puts it on PATH, then `sim.bat` / `build.bat` /
  `prog.bat` / `wave.bat` / `run-all.bat` mirror the Makefile targets. Output is
  English on purpose (console codepage 936 would garble Chinese; `chcp 65001`
  breaks batch parsing on some cmd builds). Verified under Wine with the real
  Windows binaries: bitstream md5 matches the Linux build byte for byte.
- `./setup-offline.sh --check` – platform self-test (Debian-family amd64 only);
  the script refuses to run elsewhere with an actionable message instead of an
  `apt-get: command not found` trace. Override with `FPGA_SKIP_PLATFORM_CHECK=1`.
- `make mismatch` – clock-parameter bug demo: DUT believes 12 MHz while the
  testbench drives 50 MHz (`SCALE=1000` keeps it fast). `mismatch-real` uses the
  real frequencies, `mismatch-slow` swaps the mistake. Self-checks that the
  deviation equals the ratio of the two clock frequencies.

## Gotchas

- The iCEstick 12 MHz oscillator is pin **21**, not 35 (35 is PLLGND). LED D1 is
  pin 99, LEDs D1..D5 are 99/98/97/96/95.
- nextpnr `.pcf` pin names for `tq144` are plain package numbers, and only bonded
  IO pins exist; an unknown name fails with "package does not have a pin named".
- nextpnr `--freq` is what produces the timing check; the JSON report in
  `build/blink.rpt` holds `fmax` and `utilization`.
- The offline bundle is Debian 13 amd64 only. Windows users must go through WSL2
  (`docs/WINDOWS.md`); `.gitattributes` pins LF so a Windows clone does not break
  the shell scripts with `$'\r': command not found`.
- `--freq` and the design's `CLK_HZ` parameter are independent declarations and
  must agree. 12 MHz is currently repeated in `blink.v`, `icestick_top.v` and
  the `Makefile`; changing board means changing all three.
- This container is headless, so GTKWave cannot open a window; use `make wave`
  or read `build/blink.vcd` elsewhere.

## Third-party projects (vendored under `vendor/`)

Upstream URLs, commit SHAs, licences and local patches are recorded in
`vendor/README.md`. All four are trimmed to source only (upstream trees are
100–280 MB, mostly `.vcd` dumps and tutorial images) and each builds standalone:

| Project | Command | Expected |
| --- | --- | --- |
| picorv32 | `make -C vendor/picorv32 test TOOLCHAIN_PREFIX=riscv64-unknown-elf- COMPRESSED_ISA=` | `ALL TESTS PASSED.` (90838 instructions) |
| picosoc | `make -C vendor/picorv32/picosoc hx8kdemo_fw.hex hx8ksim hx8kdemo.bin CROSS=riscv64-unknown-elf-` | UART prints `Booting..`; 5233/7680 LC（加中文注释后行号变化，逻辑不变） |
| icestick-t03-inv | `make -C vendor/icestick-t03-inv sim sint` | `FIN de la simulacion`; 3 LC |
| femtosoc | `make -C vendor/femtosoc ICESTICK.synth` (must fail: 1303/1280) then `ICEBREAKER.synth` (2395/5280) | |
| vhdl (own) | `make vhdl` | `PASS: 20 toggles in 40 clocks` (GHDL) |

`./run-all.sh` runs all six and prints a PASS/FAIL summary; the femtosoc
HX1K overflow counts as PASS (it is the expected outcome).

VHDL is simulation-only here: Debian ships no `ghdl-yosys-plugin`, so
`vhdl/blink.vhd` cannot be synthesised to an iCE40 bitstream with yosys.

## Offline / intranet deployment

`setup-offline.sh` installs from `vendor/debs/*.deb` via a generated local apt
repository (`deb [trusted=yes] file://.../vendor/debs ./`) rather than
`dpkg -i`, so apt resolves dependencies and never downgrades a newer system
package. `REPRODUCE.md` is the user-facing manual.

The debs are committed to git under `vendor/debs/` (121 packages, ~228 MB,
Debian 13 amd64) so that a single clone or ZIP download is everything an
intranet machine needs — the user has no internet-connected machine to fetch a
separate bundle from. Largest single file is 59 MB, under GitHub's 100 MB limit.

A Release (`offline-deps-v1`) holds the same set as one tarball for convenience;
`tools/fetch-deps.sh` unpacks it into `vendor/debs/` if that directory is ever
missing. Do not re-add `vendor/debs/` to `.gitignore`.

Gotchas learned while building the bundle:

- `make` is not a dependency of any toolchain package — it must be named
  explicitly or minimal systems fail with `make: not found`.
- `fpga-icestorm-chipdb` is only a **Recommends** of `fpga-icestorm`. Computing
  the closure with `apt-cache depends --recurse --no-recommends` silently drops
  it, and `icetime` then fails with `Can't find chipdb file for device 5k`.
- GTKWave is deliberately excluded: it drags in ~96 MB of GTK/fonts and is
  useless without a display. Use `sim/vcd2txt.py` instead.

Validation recipe (reproducible, proves the bundle needs no network):

```sh
sudo debootstrap --variant=minbase trixie /tmp/chroot http://deb.debian.org/debian
sudo mount -t proc proc /tmp/chroot/proc && sudo mount --bind /dev /tmp/chroot/dev
sudo unshare -n chroot /tmp/chroot /bin/bash -c 'cd /work && ./setup-offline.sh && ./run-all.sh'
```

Result: 6/6 PASS. Re-run this after changing the package list.

## Workspace scratch area

Original upstream clones live in `/workspace/project/fpga-projects` (not
tracked here) and are large; `make clean` there before copying the workspace.

## Editor support

`tools/vscode/` holds the extensions as `.vsix` (TerosHDL, vaporview,
VerilogHDL, VHDL Formatter) plus `install-extensions.sh`, which installs all of
them via `code` / `code-server`. Works offline; TerosHDL bundles its own
`vhdl_ls` binary, so no runtime download is needed.
`.vscode/settings.json` maps `.vhd/.vhdl/.vho` to the `vhdl` language id;
VSCode has no built-in VHDL support, which is why files show up as plain
text until the extension is installed.
