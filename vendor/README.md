# vendor/ — 第三方工程（已裁剪，可直接构建）

这里的代码都来自上游开源工程，只做了三件事：

1. 删掉构建产物和图片（上游仓库动辄 100~280 MB，其中 88 MB 是一个 `.vcd` 波形文件）；
2. 修掉在新版本工具链上跑不通的地方（仅 `icestick-t03-inv`，见下表）；
3. **给注释加了中文**：英文原注释一律保留，中文紧跟在下面（详见下节）。

每个目录都能独立 `make`，不依赖外部文件。

## 中文注释

代码逻辑一行未改，只动了注释。约定是"英文原文在上，中文在下"：

```verilog
// Memory Interface          <- 上游原文，保留
// 存储器接口：取指和数据读写都走这里   <- 新增中文
```

已标注的文件：

| 文件 | 说明 |
| --- | --- |
| `picorv32/picorv32.v` | CPU 核主体：接口定义、译码器、状态机、乘法器、总线接口 |
| `picorv32/testbench.v` | 测试平台的作用与随机数算法 |
| `picorv32/picosoc/picosoc.v` | SoC 顶层、SRAM 替换说明 |
| `picorv32/picosoc/simpleuart.v` | 串口发送模块 |
| `picorv32/picosoc/spimemio.v` | SPI Flash 取指接口 |
| `picorv32/picosoc/hx8kdemo.v` | HX8K 板级顶层 |
| `picorv32/picosoc/firmware.c` | C 固件：启动、内存测试、SPI 命令、基准测试 |
| `femtosoc/RTL/femtosoc.v` | SoC：地址映射、IO 一热译码、各设备说明 |
| `icestick-t03-inv/inv.v`、`inv_tb.v` | 原注释是西班牙语，改写为中英双语 |

**没有标注的**：`femtosoc/RTL/PROCESSOR/` 下的 10 个处理器核版本
（每个 100+ 行注释，内容高度重复）、`dhrystone/`、`tests/`、`scripts/`。
需要哪一个告诉我。

---

## picorv32

| 项目 | 内容 |
| --- | --- |
| 上游 | https://github.com/YosysHQ/picorv32 |
| 提交 | `ef203c2b0a3fb793280f5114941416c425c5b461` |
| 许可证 | ISC（见 `COPYING`） |
| 本地修改 | 仅注释加中文（代码未改） |

包含 `picorv32.v`、testbench、`firmware/`、`tests/`、`scripts/`，以及子目录
`picosoc/`（一个完整的 SoC：CPU + SPI Flash + UART）。

```sh
make test TOOLCHAIN_PREFIX=riscv64-unknown-elf- COMPRESSED_ISA=
cd picosoc && make hx8kdemo_fw.hex hx8ksim hx8kdemo.bin CROSS=riscv64-unknown-elf-
```

删掉的内容：`*.vvp`、`*.vcd`、`picosoc/testbench.vcd`（88 MB）、综合产物
`*.json`/`*.asc`/`*.bin`、固件编译产物。

---

## icestick-t03-inv

| 项目 | 内容 |
| --- | --- |
| 上游 | https://github.com/Obijuan/open-fpga-verilog-tutorial |
| 提交 | `b13890217359e1e1153501c1be278347ee5e7e24` |
| 路径 | `tutorial/ICESTICK/T03-inv` |
| 许可证 | GPL-2.0（见 `LICENSE`） |
| 本地修改 | **有，2 处代码修改 + 注释改中英双语** |

原版是 2015 年的代码，在新工具链上有两处跑不通：

1. `inv.v` 里同一个信号被 `wire` 声明了两次，iverilog 12 直接报错（老版本容忍）；
   删掉重复声明。
2. `Makefile` 用的是已经废弃的 `arachne-pnr`，改为 `nextpnr-ice40`；同时去掉
   了自动拉起 GTKWave 的那行（无显示器环境会卡住）。

```sh
make sim && make sint
```

删掉的内容：`images/`、`bitstreams/`（上游仓库里这一章占 5.3 MB，全是图片和预编译产物）。

---

## femtosoc

| 项目 | 内容 |
| --- | --- |
| 上游 | https://github.com/BrunoLevy/learn-fpga |
| 提交 | `f5ada24ae6cca67d99889daec2c4ee44a6e59417` |
| 路径 | `FemtoRV/` |
| 许可证 | BSD 2-Clause（见 `LICENSE.md`） |
| 本地修改 | 仅注释加中文（代码未改） |

只保留了 `RTL/`、`BOARDS/`、`TOOLS/`、`FIRMWARE/`、`Makefile`。

```sh
make ICESTICK.synth     # 预期失败：1303 LC > 1280
make ICEBREAKER.synth   # 预期成功
```

删掉的内容：`TUTORIALS/`（95 MB，全是教学图片和 GIF）、`Basic/`、`LiteX/`、
`Attic/`、`Notes/`。

> `RTL/femtosoc.v` 里有 `$readmemh("FIRMWARE/firmware.hex", RAM)`，上游仓库
> 本身也不带这个 hex（yosys 只告警不报错）。所以 `FIRMWARE/` 目录必须保留，
> 否则综合会报文件找不到。

---

## 没有放进来的项目

| 项目 | 原因 |
| --- | --- |
| `verilog-uart` | 依赖 Python + cocotb，本机 pip 环境损坏，未验证 |
| `serv` | 仓库无顶层 Makefile，需要额外的 FuseSoC 环境，未验证 |

没跑通的不往仓库里放，避免你照着跑却跑不起来。
