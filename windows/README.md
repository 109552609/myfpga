# Windows 脚本（不需要 WSL / bash / make）

这一组 `.bat` 让仓库在**原生 Windows** 上跑起来。只依赖一个东西：
[OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build/releases) 的 Windows 版。

## 1. 准备工具链

下载 `oss-cad-suite-windows-x64-YYYYMMDD.tgz`（约 580 MB，解压后约 2.1 GB）。
**放哪个盘都行**，不一定要在 C 盘。

三种放法，任选一种：

| 放法 | 要不要配置 |
| --- | --- |
| 放在仓库里：`myfpga\oss-cad-suite\` | 不用，自动找到 |
| 放在仓库旁边：`D:\fpga\oss-cad-suite\`（和 `myfpga` 平级） | 不用，自动找到 |
| 放任意位置：`D:\tools\oss-cad-suite\` | 要设环境变量 |

设环境变量（永久生效，之后新开的窗口都能用）：

```bat
setx OSS_CAD_SUITE "D:\tools\oss-cad-suite"
```

> `setx` 只对**新开**的命令行窗口生效，当前窗口要关掉重开。
> 只想临时用一次的话，用 `set` 而不是 `setx`。

`env.bat` 的查找顺序：

1. `%OSS_CAD_SUITE%`
2. `<仓库>\oss-cad-suite\`
3. `<仓库的上一级>\oss-cad-suite\`
4. `C:\oss-cad-suite`
5. `%USERPROFILE%\oss-cad-suite`
6. `%LOCALAPPDATA%\oss-cad-suite`

## 1.5 套件和仓库不在一个地方怎么办

GitHub 上点 "Download ZIP" 解压后通常是 `myfpga-main\myfpga-main\`，套了两层，
这很正常，进内层那个目录就行。

如果套件和仓库离得远，比如：

```
D:\fpga\oss-cad-suite\              ← 套件
D:\code\myfpga-main\myfpga-main\   ← 仓库
```

自动查找够不着，必须设环境变量：

```bat
setx OSS_CAD_SUITE "D:\fpga\oss-cad-suite"
```

**然后关掉当前窗口，重新开一个 cmd**（`setx` 不影响已打开的窗口）：

```bat
cd /d D:\code\myfpga-main\myfpga-main
windows\run-all.bat
```

忘了设、或者路径写错时，脚本会列出它找过的每一个位置，照着报错改就行。

## 2. 用法

双击或在 cmd 里运行：

| 脚本 | 等价命令 | 作用 |
| --- | --- | --- |
| `run-all.bat` | `make` | 仿真 + 生成 bitstream，输出 PASS/FAIL 汇总 |
| `sim.bat` | `make sim` | iverilog 编译 testbench，vvp 运行 |
| `build.bat` | `make bit` | yosys → nextpnr-ice40 → icepack |
| `prog.bat` | `make prog` | 用 iceprog 烧进板子 |
| `wave.bat` | `make wave` | 用 GTKWave 打开 `build\blink.vcd` |

`env.bat` 不单独运行，它被上面几个脚本调用，负责找到套件并配好 PATH。

## 3. 输出为什么是英文

Windows 控制台的默认代码页可能是 936（GBK），中文输出会变成乱码；改成
`chcp 65001` 又会和某些老版本 cmd 的批处理解析冲突。所以脚本的**输出**用英文，
**注释和文档**用中文。源码和 testbench 的输出不受影响。

## 4. 已知限制

- **VHDL 不能综合**：OSS CAD Suite 的 `ghdl-yosys-plugin` 只提供 linux-x64 和
  darwin-arm64，Windows 版没有。VHDL 只能仿真，而且要另外装 GHDL 的 Windows 版
  （不在这个套件里）。Verilog 部分不受影响。
- **`vendor/` 里的工程跑不了**：picorv32 / picosoc / FemtoRV 需要 bash 脚本和
  riscv64 交叉编译器，Windows 上没有。
- **烧录需要驱动**：`iceprog` 通过 libusb 访问 USB，第一次用要先装驱动（见
  [docs/WINDOWS.md](../docs/WINDOWS.md) 的 B5 小节）。
