# 在 Windows 10 上使用这个仓库

## 结论

**Windows 原生跑不了。** 工具链是 Debian 13 (trixie) amd64 的 `.deb` 包，
`setup-offline.sh` 依赖 `apt-get` / `dpkg-deb`。

用 **WSL2**，仓库原样可用，一条命令都不用改。

## 各部分能不能用

| 组件 | Windows 原生 | WSL2 |
| --- | --- | --- |
| `vendor/debs/`（yosys / iverilog / nextpnr / ghdl） | ❌ Linux 二进制 | ✅ 原样可用 |
| `setup-offline.sh` | ❌ 没有 apt | ✅ |
| `Makefile` / `run-all.sh` | ⚠️ 要 MSYS2 提供 make/bash，工具链另装 | ✅ |
| RTL、testbench、`sim/vcd2txt.py` | ✅ 纯文本 | ✅ |
| `tools/vscode/` 四个插件 | ✅ TerosHDL 内含 `vhdl_ls.exe` | ✅ |
| 烧板子（`make prog`） | ⚠️ 需要 Windows 版 iceprog | ⚠️ 需要 usbipd-win |

先自检当前环境：

```sh
./setup-offline.sh --check
```

---

## 路线 A：WSL2（推荐）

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

**完全离线时**（内网机器）：`wsl --install` 需要联网下载发行版，用不了。
在任意一台能上网的机器上下载 Ubuntu 的 WSL rootfs（`cloud-images.ubuntu.com/wsl/`
下的 `ubuntu-noble-wsl-amd64-*.rootfs.tar.gz`），拷进来后导入：

```powershell
mkdir C:\WSL\Ubuntu-24.04
wsl --import Ubuntu-24.04 C:\WSL\Ubuntu-24.04 D:\下载\ubuntu-noble-wsl-amd64.rootfs.tar.gz --version 2
wsl -d Ubuntu-24.04
```

导入的发行版默认以 root 登录，可以自己建普通用户，也可以就这么用。

### A3. 把仓库放进 WSL 自己的文件系统

```bash
# 在 WSL 里执行
cp -r /mnt/c/Users/你的用户名/Downloads/myfpga ~/myfpga
cd ~/myfpga
sudo ./setup-offline.sh
make
```

**不要放在 `/mnt/c/` 下编译。** 那是 9p 跨文件系统挂载，解包 124 个 deb 会慢
5–10 倍，`make` 反复读写 `build/` 也会明显卡顿。

### A4. VSCode 连上去

1. 装扩展 **WSL**（`ms-vscode-remote.remote-wsl`）
2. `Ctrl+Shift+P` → `WSL: Reopen Folder in WSL`，或从 WSL 终端执行 `code .`
3. 插件要装在 **WSL 侧**，不是 Windows 侧：

```bash
cd ~/myfpga
./tools/vscode/install-extensions.sh     # 会自动找到 WSL 里的 code
```

装完 `Ctrl+Shift+P` → `Developer: Reload Window`。

状态栏左下角会显示 `WSL: Ubuntu-24.04`，表示当前窗口的终端、编译、调试都在 Linux 里。

### A5. 看波形

Windows 10 的 WSL2 **没有 WSLg**，`$DISPLAY` 为空，`make wave` 会自动退回
ASCII 波形（这是仓库本来就设计好的行为）。

三种看法，按省事排序：

1. **Windows 侧用 vaporview 打开 VCD**（推荐）
   `make wave` 生成 `build/blink.vcd` 后，在 Windows 的 VSCode 里打开
   `\\wsl$\Ubuntu-24.04\home\你的用户名\myfpga\build\blink.vcd`，
   装 vaporview 扩展即可看到波形。
2. **把文件拷到 Windows**
   `cp build/blink.vcd /mnt/c/Users/你的用户名/Desktop/`，然后在 Windows 侧打开。
3. **装 X server**（VcXsrv 或 X410），然后：

```bash
export DISPLAY=$(grep -m1 nameserver /etc/resolv.conf | awk '{print $2}'):0
make wave        # 现在会启动 GTKWave
```

### A6. 烧板子（USB）

WSL2 默认看不到 USB 设备，`iceprog` 会报找不到设备。用 usbipd-win 把板子
转发进 WSL：

```powershell
# 管理员 PowerShell
winget install --interactive --exact dorssel.usbipd-win
usbipd list                      # 找到 iCEstick 的 BUSID，例如 2-1
usbipd bind --busid 2-1          # 只需做一次
usbipd attach --wsl --busid 2-1  # 每次插拔后都要重新执行
```

然后在 WSL 里确认：

```bash
lsusb | grep -i lattice          # 应能看到 Lattice Semiconductor
sudo make prog
```

嫌麻烦的话，烧录这一步可以在 Windows 侧做（见路线 B），或者直接用 Linux 虚拟机。

### A7. WSL2 常见问题

| 现象 | 原因 / 解决 |
| --- | --- |
| `bash: $'\r': command not found` | 文件是 CRLF 行尾。仓库带 `.gitattributes`，若仍出现：`git config --global core.autocrlf input`，然后重新 checkout |
| `git status` 显示所有文件都被修改 | `/mnt/c` 上文件权限映射问题，`git config core.fileMode false` |
| 编译很慢 | 仓库放在了 `/mnt/c`，按 A3 挪到 `~/` |
| 内存被 WSL 吃光 | 建 `C:\Users\你\.wslconfig`，写 `[wsl2]` + `memory=4GB`，然后 `wsl --shutdown` |
| `make` 老是重编 | WSL 时钟漂移，`sudo hwclock -s` 同步 |
| 磁盘越来越大 | `wsl --shutdown` 后压缩 `ext4.vhdx`（`diskpart` 或 `Optimize-VHD`） |

---

## 路线 B：原生 Windows（不推荐，但可行）

仓库里的东西一个都用不上，需要自己准备：

1. **工具链**：[OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build/releases)
   的 Windows zip，解压后里面有 `yosys.exe`、`iverilog.exe`、`vvp.exe`、
   `nextpnr-ice40.exe`、`verilator.exe`、`gtkwave.exe`。
2. **make / bash**：Git for Windows 自带 bash 但没有 make。装
   [MSYS2](https://www.msys2.org/)，`pacman -S make`，用 MSYS2 的 shell。
3. **把 OSS CAD Suite 的 `bin` 加进 PATH**，然后：

```bash
cd /c/Users/你/Downloads/myfpga
make sim          # iverilog + vvp
make bit          # yosys -> nextpnr -> icepack
```

限制：

- `vendor/debs/`（230 MB）完全用不上，`setup-offline.sh` 会直接拒绝执行并说明原因
- `run-all.sh` 里调用的 `python3`、`grep`、`awk` 在 MSYS2 里都有，但个别路径可能要对
- 版本和仓库锁定的不一致（Debian 的 yosys 0.52 / iverilog 12.0），结果可能有细微差异

---

## 路线 C：Linux 虚拟机

VirtualBox / VMware 装 Ubuntu 24.04，然后把仓库拷进去。等价于路线 A，
但要多分几个 GB 内存和磁盘。适合：公司电脑不允许开 WSL2、或者需要接 USB 设备
又不想折腾 usbipd。

---

## 自检清单

在 WSL 里依次执行，全过就说明环境没问题：

```sh
uname -m                          # 应为 x86_64
./setup-offline.sh --check        # 应输出"支持"
make sim                          # 应打印 PASS: 20 toggles in 40 clocks
make bit                          # 应生成 build/blink.bin
make mismatch                     # 应打印 PASS: 偏差 4.1667 ...
```

有问题先看本文 A7 小节，再看仓库根目录 `README.md` 的"单独验证每个工程"。
