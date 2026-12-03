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

依赖包已随仓库提供：`vendor/debs/` 里是 124 个 deb（约 230 MB），clone 或下载 ZIP
就全都有了，不需要另外下载任何东西。目标机器不能联网时：

```sh
./setup-offline.sh     # 用 vendor/debs 建本地 apt 仓库并安装
./run-all.sh           # 一键验证：7 项全 PASS
```

完整步骤见 **[REPRODUCE.md](REPRODUCE.md)**，包括：

- 怎么下载和校验依赖包；
- 内网机器上的安装与验证命令；
- 每个工程的单独跑法、期望输出、产物大小；
- 系统版本不匹配时的替代方案；
- 我怎么在一个断网的干净 Debian 13 里验证这套包确实可用。

**Windows 10 用户请看 [docs/WINDOWS.md](docs/WINDOWS.md)**。离线包是 Debian amd64 的
`.deb`，Windows 上装不了；但仓库自带 `windows\*.bat`，配合
[OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build/releases) 的 Windows 版
就能在**原生 Windows** 上跑通仿真和 bitstream（不需要 WSL、bash、make），
实测产物与 Linux 版逐字节相同。装了 WSL2 的话也可以直接用 `./setup-offline.sh`。

## 仓库里有什么

```
src/blink.v          LED blinker (parameterized clock divider)
vhdl/blink.vhd       the same blinker in VHDL, for side-by-side comparison
vhdl/blink_tb.vhd    its testbench (GHDL)
.vscode/             editor settings: VHDL file association + recommended extension
src/icestick_top.v   board wrapper: pins the design to a real device
sim/blink_tb.v       self-checking testbench
sim/blink_clk_mismatch_tb.v  时钟参数写错会怎样（可复现实验）
sim/vcd2txt.py       ASCII waveform renderer for headless machines
constraints/         pin constraints (.pcf)
build/               generated output (git-ignored)

setup.sh             在线安装工具链（apt）
setup-offline.sh     离线安装工具链（用 vendor/debs 建本地 apt 仓库）
run-all.sh           一键跑全部工程，输出 PASS/FAIL 汇总
tools/fetch-deps.sh  在有网机器上下载离线依赖包
tools/vscode/        4 个 VSCode 插件安装包 + 一键安装脚本（内网离线用）
windows/             原生 Windows 批处理脚本（不需要 WSL/bash/make）
docs/WINDOWS.md      Windows 10 上的用法（原生 / WSL2 / 虚拟机三条路线）
REPRODUCE.md         内网离线复现手册
.gitattributes       全仓库 LF 行尾，防止 Windows 上 clone 后脚本报错

vendor/picorv32          picorv32 CPU + picosoc（SoC）
vendor/icestick-t03-inv  教程 T03 非门（已迁移到 nextpnr）
vendor/femtosoc          FemtoRV 的 RISC-V SoC
vendor/README.md         上游地址、提交号、许可证、改了哪里
```

**注释是双语的**：所有源码里的英文注释都保留，中文翻译紧跟在下一行。
自己写的代码、以及 vendor 里的核心 RTL / C 固件都已标注，
代码逻辑没有任何改动（见 `vendor/README.md` 的"中文注释"一节）。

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

## 单独验证每个工程

所有命令都在**仓库根目录**执行。带 `-C` 的命令会自己切到子目录，不需要手动 `cd`。

> Verilog 是编译型流程：`make sim` 内部就是 `iverilog`（编译）+ `vvp`（运行），
> 屏幕上的输出就是仿真跑出来的结果，没有额外要执行的东西。
> 用 `make -n sim` 可以看到它实际展开成哪两条命令。

### 1. blink（自己的设计）

```sh
make clean && make sim lint bit
```

期望：

```
PASS: 20 toggles in 40 clocks (half period 2 clocks)
ICESTORM_LC:  68/ 1280
```

产物：`build/blink.bin`（32220 字节）

### 2. picorv32（RISC-V CPU 指令测试）

```sh
make -C vendor/picorv32 clean
make -C vendor/picorv32 test TOOLCHAIN_PREFIX=riscv64-unknown-elf- COMPRESSED_ISA=
```

两个参数不能省：`TOOLCHAIN_PREFIX` 覆盖 Makefile 里写死的工具链路径，
`COMPRESSED_ISA=` 关掉 R 压缩指令（Debian 的 riscv 工具链没编 rv32imc 的 libgcc）。

期望：`ALL TESTS PASSED.`（90838 条指令，CPI 4.58）

### 3. picosoc（C 固件 → SoC 仿真 → bitstream）

```sh
make -C vendor/picorv32/picosoc hx8kdemo_fw.hex hx8ksim hx8kdemo.bin CROSS=riscv64-unknown-elf-
```

期望：UART 打印 `Booting..` / `Press ENTER to continue..`；`ICESTORM_LC: 5233/ 7680`（注：加注释会改变源码行号，yosys 的优化对行号敏感，
LC 数字会有几十个的波动，逻辑完全不变）

产物：`vendor/picorv32/picosoc/hx8kdemo.bin`（135100 字节）

### 4. 教程非门

```sh
make -C vendor/icestick-t03-inv clean
make -C vendor/icestick-t03-inv sim sint
```

期望：`FIN de la simulacion`；`ICESTORM_LC: 3/ 1280`

产物：`vendor/icestick-t03-inv/inv.bin`（32220 字节）

### 5. FemtoRV（先失败，再成功）

```sh
make -C vendor/femtosoc clean
make -C vendor/femtosoc ICESTICK.synth      # 预期失败：1303/1280，芯片装不下
make -C vendor/femtosoc ICEBREAKER.synth    # 预期成功：2395/5280
```

这一步只做综合，没有仿真，所以它不是"运行"，而是验证设计能否塞进芯片。

产物：`vendor/femtosoc/femtosoc.bin`（104090 字节）

### 检查全部产物

```sh
ls -l build/blink.bin \
      vendor/picorv32/picosoc/hx8kdemo.bin \
      vendor/icestick-t03-inv/inv.bin \
      vendor/femtosoc/femtosoc.bin
```

大小应依次为 32220 / 135100 / 32220 / 104090 字节。

### 证明真的不需要联网

```sh
sudo unshare -n ./run-all.sh; echo "退出码=$?"
```

`unshare -n` 切断该进程的所有网络接口，能跑通即说明全程没有访问外网。
以 root 运行会让工作目录产物变成 root 所有，必要时 `sudo chown -R $USER .` 收回。

### 日志

`run-all.sh` 把每一步的完整输出写到 `/tmp/run_*.log`：

```
/tmp/run_blink.log            /tmp/run_tutorial.log
/tmp/run_picorv32.log         /tmp/run_femtosoc_hx1k.log
/tmp/run_picosoc.log          /tmp/run_femtosoc_up5k.log
```

## VHDL 与编辑器（VSCode / TerosHDL）

仓库里现在两种语言并存：`src/blink.v` 和 `vhdl/blink.vhd` 是同一个 LED 闪烁器，
可以并排对照着看。

### VSCode 里 VHDL 关键字不高亮的原因

VSCode 内置**不支持 VHDL**。没装扩展时，`.vhd` 文件按"纯文本"打开，
右下角语言模式显示 `Plain Text`，所以没有任何着色。这不是配置坏了。

确认方法：`Ctrl+K` 然后 `M`，如果能选到 `VHDL`，说明扩展在；
如果列表里没有，就是没装扩展。

### 安装编辑器插件（内网离线）

插件市场在内网打不开，所以安装包已经放进仓库（4 个，共约 71 MB）：

```sh
./tools/vscode/install-extensions.sh          # 自动找 code / code-server，一键全装
./tools/vscode/install-extensions.sh --list   # 只看清单
```

| 插件 | 体积 | 作用 |
| --- | --- | --- |
| TerosHDL 7.0.3 | 69 MB | 高亮、补全、诊断、层次图、FSM 图、调仿真器 |
| vaporview 1.6.1 | 1.2 MB | 编辑器内看波形（VCD / FST / GHW） |
| VerilogHDL 1.29.1 | 0.9 MB | Verilog/SystemVerilog 支持（可选，和 TerosHDL 语法重叠） |
| VHDL Formatter 1.0.5 | 13 KB | 格式化 VHDL（`Shift+Alt+F`） |

图形界面也行：扩展面板右上角 `...` → `Install from VSIX...`。装完执行
`Developer: Reload Window`。细节见 `tools/vscode/README.md`。

装完重启 VSCode，打开 `vhdl/blink.vhd`，右下角应显示 `VHDL` 且关键字有颜色。

TerosHDL 注册了这些扩展名：`.vhd` `.vhdl` `.vho`（VHDL）、`.v` `.vh` `.vl`（Verilog）、
`.sv` `.svh`（SystemVerilog）。仓库的 `.vscode/settings.json` 已写好文件关联，
`.vscode/extensions.json` 已把它们列为推荐扩展。

### 把 TerosHDL 接到 GHDL

命令面板 → `TerosHDL: Tool Manager` → 把 GHDL 路径设为 `/usr/bin/ghdl`
（`setup-offline.sh` 已经装好 GHDL 5.0.1）。之后就能在编辑器里点运行。

不想用图形界面也可以直接用命令行：

```sh
make vhdl        # GHDL 分析 + 细化 + 仿真
make vhdl-wave   # 再导出 VCD，有显示器开 GTKWave，否则打印 ASCII 波形
```

期望输出与 Verilog 版一致：`PASS: 20 toggles in 40 clocks`。

### 限制

VHDL 目前**只能仿真，不能直接综合成 iCE40 bitstream**：Debian 仓库里没有
`ghdl-yosys-plugin`，要综合得自己从源码编译这个插件，或者用 Vivado/Quartus。

## Design

`blink` toggles an LED once every `CLK_HZ / (2 * BLINK_HZ)` clock cycles.
On the iCEstick the 12 MHz oscillator is on pin 21 and LED D1 on pin 99; the
board has no reset button, so `icestick_top` ties `rst_n` high and relies on
iCE40 registers powering up at 0.

The testbench shrinks the parameters (`CLK_HZ=16`, `BLINK_HZ=4`) so a full
toggle period fits in a few dozen simulation cycles, then checks the number of
toggles against the expected value.

### 时钟参数写错了会怎样（可以自己复现）

`CLK_HZ` 是设计者对板子的**声明**，芯片和工具链都无法自动得知。写错不会报错，
只会让 LED 的节奏不对。`sim/blink_clk_mismatch_tb.v` 把这件事做成可复现的实验：
**设计参数一行不改，只改测试平台驱动的时钟周期**。

```sh
make mismatch        # 写 12 MHz、板子 50 MHz（等比缩小 1000 倍，秒出结果）
make mismatch-real   # 同上，用真实频率，跑 1200 万个时钟周期
make mismatch-slow   # 反向：写 50 MHz、板子其实是 12 MHz
```

`make mismatch` 的输出：

```
设计假设 CLK_HZ = 12000 Hz, BLINK_HZ = 1 Hz
板子实际       = 50000 Hz (周期 20000.000 ns)
设计期望周期   = 1000000000.000 ns  (1 Hz)
实测 LED 周期  = 240000000.000 ns  (4.167 Hz)
结论: 实际比设计意图快 4.167 倍 —— LED 闪得太快
PASS: 偏差 4.1667 = 实际时钟/设计时钟 (50000/12000)
```

三件值得注意的事：

1. **偏差恰好等于两个频率之比**（50/12 = 4.167）。测试平台把这个关系写成断言，
   所以它不只是打印，而是一个能抓住回归的自检。
2. 设计**永远认为自己是对的**：它按 `CLK_HZ` 算出 600 万个时钟是半秒，
   仿真里没有任何内部信号能暴露这个错误——错的是它对外部世界的假设。
3. 这类 bug 只能靠**单一事实来源**防：频率在一处定义，换板子时一并改。
   当前 12 MHz 出现在三处（`blink.v` 默认值、`icestick_top.v` 例化、
   `Makefile` 的 `FREQ_MHZ`），漏改一处就会出现"逻辑按 12 MHz 分频、
   时序按 50 MHz 分析"的错配。

默认 `SCALE=1000` 是等比缩小：时间数值同步缩小 1000 倍，**频率比例不变**，
结论完全一样。这样既跑得快，又不失真。

## Porting to another board

1. Add `constraints/<board>.pcf` with your clock and LED pins.
2. Override the Makefile variables:

```sh
make bit PCF=constraints/myboard.pcf TOP=my_top DEVICE=hx8k PACKAGE=ct256 FREQ_MHZ=100
```

## 第三方工程（vendor/）

全部来自上游开源仓库，已裁剪到可直接构建（见 `vendor/README.md`）。命令见上一节
「单独验证每个工程」，这里只列实测结果：

| 工程 | 内容 | 实测结果 |
| --- | --- | --- |
| picorv32 | RISC-V CPU 核 + 指令测试 | `ALL TESTS PASSED.`（90838 条指令，CPI 4.58） |
| picosoc | CPU + SPI Flash + UART 的完整 SoC | UART 打印 `Booting..`；5233/7680 LC |
| icestick-t03-inv | 教程 T03 非门（已迁移到 nextpnr） | 3 个 LC，`inv.bin` 32220 B |
| femtosoc | FemtoRV 的 RISC-V SoC | HX1K 溢出 1303/1280；UP5K 通过 2395/5280，17.89 MHz |
| vhdl | 同一闪烁器的 VHDL 版（GHDL） | `PASS: 20 toggles in 40 clocks` |

一键跑全部并给出 PASS/FAIL 汇总：

```sh
./run-all.sh
```
