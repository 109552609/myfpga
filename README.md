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

## 内网 / 离线部署

依赖包已随仓库提供：`vendor/debs/` 里是 121 个 deb（约 228 MB），clone 或下载 ZIP
就全都有了，不需要另外下载任何东西。目标机器不能联网时：

```sh
./setup-offline.sh     # 用 vendor/debs 建本地 apt 仓库并安装
./run-all.sh           # 一键验证：6 项全 PASS
```

完整步骤见 **[REPRODUCE.md](REPRODUCE.md)**，包括：

- 怎么下载和校验依赖包；
- 内网机器上的安装与验证命令；
- 每个工程的单独跑法、期望输出、产物大小；
- 系统版本不匹配时的替代方案；
- 我怎么在一个断网的干净 Debian 13 里验证这套包确实可用。

## 仓库里有什么

```
src/blink.v          LED blinker (parameterized clock divider)
src/icestick_top.v   board wrapper: pins the design to a real device
sim/blink_tb.v       self-checking testbench
sim/vcd2txt.py       ASCII waveform renderer for headless machines
constraints/         pin constraints (.pcf)
build/               generated output (git-ignored)

setup.sh             在线安装工具链（apt）
setup-offline.sh     离线安装工具链（用 vendor/debs 建本地 apt 仓库）
run-all.sh           一键跑全部工程，输出 PASS/FAIL 汇总
tools/fetch-deps.sh  在有网机器上下载离线依赖包
REPRODUCE.md         内网离线复现手册

vendor/picorv32          picorv32 CPU + picosoc（SoC）
vendor/icestick-t03-inv  教程 T03 非门（已迁移到 nextpnr）
vendor/femtosoc          FemtoRV 的 RISC-V SoC
vendor/README.md         上游地址、提交号、许可证、改了哪里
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

## 第三方工程（vendor/）

全部来自上游开源仓库，已裁剪到可直接构建（见 `vendor/README.md`）：

| 工程 | 跑法 | 实测结果 |
| --- | --- | --- |
| picorv32 | `make -C vendor/picorv32 test TOOLCHAIN_PREFIX=riscv64-unknown-elf- COMPRESSED_ISA=` | `ALL TESTS PASSED.`（90838 条指令，CPI 4.58） |
| picosoc | `make -C vendor/picorv32/picosoc hx8kdemo_fw.hex hx8ksim hx8kdemo.bin CROSS=riscv64-unknown-elf-` | UART 打印 `Booting..`；5141/7680 LC；`hx8kdemo.bin` 135100 B |
| icestick-t03-inv | `make -C vendor/icestick-t03-inv sim sint` | 非门 3 个 LC；`inv.bin` 32220 B |
| femtosoc (HX1K) | `make -C vendor/femtosoc ICESTICK.synth` | 预期溢出：1303/1280 LC |
| femtosoc (UP5K) | `make -C vendor/femtosoc ICEBREAKER.synth` | 2395/5280 LC，17.89 MHz；`femtosoc.bin` 104090 B |

一键跑全部并给出 PASS/FAIL 汇总：

```sh
./run-all.sh
```
