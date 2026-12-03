# 在 Windows 10 上使用这个仓库

## 结论

工具链是 Debian 13 (trixie) amd64 的 `.deb` 包，`setup-offline.sh` 依赖
`apt-get` / `dpkg-deb`，**Windows 原生装不了这套离线包**。

但仓库自带一组 Windows 批处理脚本（`windows\*.bat`），配合
[OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build/releases) 的
Windows 版，可以在**不装 WSL、不装 bash、不装 make** 的情况下完整跑通仿真和
bitstream 生成。这条路我实测过，产物和 Linux 版**逐字节相同**（见 B7）。

三条路线，按你的条件选：

| 路线 | 前提 | 说明 |
| --- | --- | --- |
| **B. 原生 Windows** | 能拿到 580 MB 的 OSS CAD Suite | 仓库自带脚本，**推荐**（无 WSL 时） |
| **A. WSL2** | Windows 10 2004+，可开虚拟化 | 仓库原样可用，`setup-offline.sh` 直接跑 |
| **C. 虚拟机** | 能装 VirtualBox / VMware | 等价于 Linux 机器，最独立 |

## 各部分能不能用

| 组件 | 原生 Windows | WSL2 |
| --- | --- | --- |
| `vendor/debs/`（124 个 deb） | ❌ Linux 二进制 | ✅ |
| `setup-offline.sh` | ❌ 没有 apt | ✅ |
| `windows\*.bat` | ✅ 需要 OSS CAD Suite | — |
| `Makefile` / `run-all.sh` | ❌ 需要 bash + make | ✅ |
| RTL、testbench、`sim/vcd2txt.py` | ✅ 纯文本 | ✅ |
| `tools/vscode/` 四个插件 | ✅ TerosHDL 内含 `vhdl_ls.exe` | ✅ |
| 烧板子 | ✅ `iceprog.exe`（需驱动） | ⚠️ 需要 usbipd-win |
| VHDL 综合 | ❌ 插件只有 linux/darwin | ❌ Debian 仓库里也没有 |

先自检当前机器：

```sh
./setup-offline.sh --check        # WSL / Linux 下用
```

---

## 路线 B：原生 Windows（无 WSL）

### B1. 下载工具链

到 [oss-cad-suite-build releases](https://github.com/YosysHQ/oss-cad-suite-build/releases)
下载 **`oss-cad-suite-windows-x64-YYYYMMDD.tgz`**，约 580 MB。

里面包含：`yosys.exe`、`iverilog.exe`、`vvp.exe`、`nextpnr-ice40.exe`、
`icepack.exe`、`iceprog.exe`、`gtkwave.exe`、`verilator.exe`。

### B2. 解压（C 盘不是必须的）

解压后约 **2.1 GB**。放哪个盘都行，脚本支持三种放法：

| 放法 | 要不要配置 |
| --- | --- |
| 仓库里：`myfpga\oss-cad-suite\` | 不用 |
| 仓库旁边：`D:\fpga\oss-cad-suite\`（与 `myfpga` 平级） | 不用 |
| 任意位置：`D:\tools\oss-cad-suite\` | 要设 `OSS_CAD_SUITE` |

C 盘空间紧张就放 D 盘：

```bat
tar -xzf %USERPROFILE%\Downloads\oss-cad-suite-windows-x64-*.tgz -C D:\tools --strip-components=1
setx OSS_CAD_SUITE "D:\tools\oss-cad-suite"
```

`setx` 写入用户环境变量，**新开的窗口**才生效；当前窗口想立刻用就再执行
`set OSS_CAD_SUITE=D:\tools\oss-cad-suite`。

> `--strip-components=1` 不能省：压缩包顶层有个 `oss-cad-suite\` 目录，
> 不去掉会变成 `D:\tools\oss-cad-suite\oss-cad-suite\`，脚本就找不到了。
> 7-Zip 图形界面里可以直接把 `oss-cad-suite` 文件夹拖出来，效果一样。

验证一下：

```bat
C:\oss-cad-suite\bin\yosys.exe -V
```

### B3. 跑

在仓库根目录：

```bat
windows\run-all.bat
```

期望输出：

```
============================================================
  1/2  simulation
============================================================
[1/2] iverilog: compile testbench
[2/2] vvp: run simulation
...
PASS: 20 toggles in 40 clocks (half period 2 clocks)

============================================================
  2/2  bitstream
============================================================
[1/3] yosys: synthesize
[2/3] nextpnr-ice40: place and route
[3/3] icepack: build bitstream

Done: build\blink.bin

============================================================
  RESULT: ALL PASSED
============================================================
```

### B4. 脚本说明

| 脚本 | 等价命令 | 作用 |
| --- | --- | --- |
| `windows\run-all.bat` | `make` | 仿真 + bitstream，打印 PASS/FAIL 汇总 |
| `windows\sim.bat` | `make sim` | iverilog 编译 + vvp 运行 |
| `windows\build.bat` | `make bit` | yosys → nextpnr → icepack |
| `windows\prog.bat` | `make prog` | iceprog 烧录 |
| `windows\wave.bat` | `make wave` | GTKWave 打开波形 |
| `windows\env.bat` | — | 被上面几个调用，负责找套件、配 PATH |

工具链不在默认位置时：

```bat
set OSS_CAD_SUITE=D:\tools\oss-cad-suite
windows\run-all.bat
```

脚本**输出是英文**：Windows 控制台默认代码页可能是 936，中文会乱码；
`chcp 65001` 又和部分 cmd 版本的批处理解析冲突。注释和文档仍是中文。

### B5. 烧板子（USB 驱动）

`iceprog` 通过 libusb 访问 USB。Windows 上第一次用需要给 iCEstick 装驱动：

1. 插上板子
2. 下载 [Zadig](https://zadig.akeo.ie/)
3. `Options` → `List All Devices`，选中 `iCEstick` / `Dual RS232-HS`
4. 驱动选 `libusbK`（或 `WinUSB`），点 `Replace Driver`
5. 然后 `windows\prog.bat`

装完之后板子会被识别成 libusb 设备，Windows 设备管理器里看不到串口是正常的。

### B6. 限制

- **VHDL 只能仿真**：`ghdl-yosys-plugin` 只有 linux-x64 / darwin-arm64 版本。
  而且 GHDL 本身不在 OSS CAD Suite 里，要另外装 Windows 版。
- **`vendor/` 里的工程跑不了**：picorv32 / picosoc / FemtoRV 依赖 bash 脚本和
  riscv64 交叉编译器。`windows\*.bat` 只覆盖仓库自己的 `blink` 设计。
- **`setup-offline.sh` 和 `vendor/debs/` 在 Windows 上完全用不上**，那是给
  Linux 机器准备的。

### B7. 这条路线验证到了什么

我用 Wine 跑真实的 Windows 二进制（`iverilog.exe` 14.0、`yosys.exe`、
`nextpnr-ice40.exe`、`icepack.exe`），确认：

- `windows\sim.bat` → `PASS: 20 toggles in 40 clocks`，退出码 0
- `windows\build.bat` → 生成 `build\blink.bin`，退出码 0
- 生成的 bitstream 和 Linux 工具链生成的 **md5 完全相同**
  （`722ede496ef14b185bf9f028fd57f23c`）
- 路径含空格（`C:\My Project\my fpga`）也能正常跑
- 工具失败时 `errorlevel` 能正确传回，汇总显示 `RESULT: FAILED` 并返回 1
- 找不到套件时给出明确提示，而不是一堆看不懂的报错

没验证到的：真实 Windows 上的控制台显示效果、Zadig 驱动安装、以及
`wave.bat` 弹出的 GTKWave 窗口（无图形环境）。

---

## 路线 A：WSL2

### A1. 前提

- Windows 10 **2004 或更新**（`winver` 查看），建议 21H2+
- BIOS 里开启虚拟化（Intel VT-x / AMD-V）
- 管理员权限

如果 `wsl --install` 提示找不到命令，先用管理员 PowerShell 打开两个功能：

```powershell
dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
```

然后重启。

### A2. 装 Ubuntu

**能联网时：**

```powershell
wsl --install -d Ubuntu-24.04
wsl --set-default-version 2
```

**完全离线时**：`wsl --install` 需要联网下载发行版，用不了。
在能上网的机器上下载 Ubuntu 的 WSL rootfs（`cloud-images.ubuntu.com/wsl/`
下的 `ubuntu-noble-wsl-amd64-*.rootfs.tar.gz`），拷进来后导入：

```powershell
mkdir C:\WSL\Ubuntu-24.04
wsl --import Ubuntu-24.04 C:\WSL\Ubuntu-24.04 D:\下载\ubuntu-noble-wsl-amd64.rootfs.tar.gz --version 2
wsl -d Ubuntu-24.04
```

### A3. 把仓库放进 WSL 自己的文件系统

```bash
cp -r /mnt/c/Users/你的用户名/Downloads/myfpga ~/myfpga
cd ~/myfpga
sudo ./setup-offline.sh
./run-all.sh
```

**不要放在 `/mnt/c/` 下编译**：那是 9p 跨文件系统挂载，解包 124 个 deb 会慢
5–10 倍。

### A4. VSCode 连上去

1. 装扩展 **WSL**（`ms-vscode-remote.remote-wsl`）
2. `Ctrl+Shift+P` → `WSL: Reopen Folder in WSL`，或从 WSL 终端执行 `code .`
3. 插件要装在 **WSL 侧**：

```bash
cd ~/myfpga
./tools/vscode/install-extensions.sh
```

### A5. 看波形

Windows 10 的 WSL2 没有 WSLg，`$DISPLAY` 为空，`make wave` 会自动退回 ASCII 波形。

想在图形界面看，三种办法：

1. Windows 侧 VSCode 装 vaporview，打开
   `\\wsl$\Ubuntu-24.04\home\你的用户名\myfpga\build\blink.vcd`
2. `cp build/blink.vcd /mnt/c/Users/你的用户名/Desktop/`，Windows 侧打开
3. 装 VcXsrv / X410，然后
   `export DISPLAY=$(grep -m1 nameserver /etc/resolv.conf | awk '{print $2}'):0`

### A6. 烧板子（USB）

WSL2 默认看不到 USB 设备，需要 usbipd-win：

```powershell
winget install --interactive --exact dorssel.usbipd-win
usbipd list
usbipd bind --busid 2-1          # 只需做一次
usbipd attach --wsl --busid 2-1  # 每次插拔后都要重新执行
```

然后 `lsusb | grep -i lattice` 应能看到板子，再 `sudo make prog`。

---

## 路线 C：虚拟机

VirtualBox / VMware 装 Ubuntu 24.04，把仓库拷进去，走 Linux 流程。
适合公司电脑不允许开 WSL2、或者需要接 USB 设备又不想折腾驱动的场景。

---

## 常见问题

| 现象 | 原因 / 解决 |
| --- | --- |
| `bash: $'\r': command not found` | 文件是 CRLF。仓库带 `.gitattributes`，若仍出现：`git config --global core.autocrlf input` 后重新 checkout |
| `git status` 显示所有文件都被修改 | `/mnt/c` 上权限映射问题：`git config core.fileMode false` |
| 编译很慢（WSL） | 仓库放在了 `/mnt/c`，挪到 `~/` |
| 内存被 WSL 吃光 | 建 `C:\Users\你\.wslconfig`，写 `[wsl2]` + `memory=4GB`，然后 `wsl --shutdown` |
| `ERROR: OSS CAD Suite not found` | 套件没解压到默认位置，用 `set OSS_CAD_SUITE=...` 指定 |
| `yosys.exe -V` 报缺 DLL | 解压不完整，重新解压；或用 `C:\oss-cad-suite\environment.bat` 配好的环境 |
| `iceprog` 找不到设备 | 没装 libusb 驱动，见 B5 |

---

## 自检清单

**原生 Windows：**

```bat
C:\oss-cad-suite\bin\yosys.exe -V
windows\run-all.bat            :: 应显示 RESULT: ALL PASSED
windows\prog.bat               :: 板子插好后应看到烧录进度
```

**WSL / Linux：**

```sh
uname -m                          # 应为 x86_64
./setup-offline.sh --check        # 应输出"支持"
make sim                          # 应打印 PASS: 20 toggles in 40 clocks
make bit                          # 应生成 build/blink.bin
```
