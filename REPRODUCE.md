# 内网离线复现手册

目标：在一台**只能连内网、没有任何外网访问**的 Linux 机器上，把这套 FPGA 环境
从零装好，并把 5 个工程全部跑出 bitstream。

整个过程不需要联网，也不需要你自己编工具链。

---

## 0. 你要带走两样东西

| 内容 | 大小 | 说明 |
| --- | --- | --- |
| 本仓库（`myfpga`） | ~5 MB | 源码 + 脚本 + 文档 + 5 个工程 |
| 依赖包 `fpga-offline-deps-debian13-amd64.tar.gz` | ~227 MB | 121 个 deb，含完整依赖闭包 |

依赖包放在 GitHub Release 里（git 仓库不适合放几百 MB 的二进制）：

```
https://github.com/109552609/myfpga/releases/download/offline-deps-v1/fpga-offline-deps-debian13-amd64.tar.gz
```

校验值（务必核对，避免传输损坏）：

```
sha256: e9a9c2b5aa98634ea3d4b8bf476fead56e21817ce89fcc43a2ffeadfeba40a88
```

---

## 1. 在有网的机器上准备

```sh
git clone https://github.com/109552609/myfpga.git
cd myfpga

# 下载依赖包并解压到 vendor/debs/
./tools/fetch-deps.sh
```

如果下载不了，就手动做同样的事：

```sh
curl -fL -o /tmp/fpga-offline-deps-debian13-amd64.tar.gz \
  https://github.com/109552609/myfpga/releases/download/offline-deps-v1/fpga-offline-deps-debian13-amd64.tar.gz

sha256sum /tmp/fpga-offline-deps-debian13-amd64.tar.gz   # 对比上面的校验值

mkdir -p vendor/debs
tar -xzf /tmp/fpga-offline-deps-debian13-amd64.tar.gz -C vendor/debs --strip-components=1
ls vendor/debs/*.deb | wc -l    # 应该是 121
```

做完后整个 `myfpga` 目录约 235 MB，把它整个拷到内网机器（U 盘 / 内网 scp / 共享目录都行）。

---

## 2. 在内网机器上确认环境

```sh
cat /etc/os-release      # 需要是 Debian 13 (trixie)
uname -m                 # 需要是 x86_64
df -h .                  # 至少留 2 GB
```

**这两个条件是硬要求**，因为 deb 包是给 Debian 13 amd64 编的。
不匹配怎么办见第 6 节。

---

## 3. 安装工具链

```sh
cd myfpga
chmod +x setup-offline.sh run-all.sh tools/fetch-deps.sh
./setup-offline.sh
```

它会做三件事：

1. 用 `vendor/debs/*.deb` 生成本地 apt 仓库索引（`Packages`）；
2. 让 apt 只从这个本地目录安装（`deb [trusted=yes] file://.../vendor/debs ./`）；
3. 补一个 Debian 漏掉的 `yosys-config` 脚本（picosoc 等上游工程会调用它）。

用本地 apt 仓库而不是 `dpkg -i`，是为了让 apt 自己解依赖，并且**不会把系统里
更新的包降级**。

成功时最后几行是这样：

```
== 3/3 验证 ==
Yosys 0.52 (git sha1 fee39a3284c90249e1d9684cf6944ffbbcbb8f90)
Icarus Verilog version 12.0 (stable) ()
"nextpnr-ice40" -- Next Generation Place and Route (Version 0.7-1+b2)
Verilator 5.032 2025-01-01 rev (Debian 5.032-1+b2)
riscv64-unknown-elf-gcc (14.2.0+19) 14.2.0

完成。下一步: ./run-all.sh
```

需要 sudo 权限，耗时约 1~2 分钟。

---

## 4. 一键跑全部（验证装对了）

```sh
./run-all.sh
```

这是我在干净系统里实测的结果，你的输出应该一样：

```
  PASS  blink         PASS: 20 toggles in 40 clocks (half period 2 clocks)
  PASS  picorv32      Instruction counter .... 90838
  PASS  picosoc
  PASS  tutorial      非门 3 个 LC
  PASS  femtosoc/hx1k 如预期溢出 ICESTORM_LC:  1303/ 1280
  PASS  femtosoc/up5k ICESTORM_LC:  2395/ 5280

  通过 6 项, 失败 0 项
  各步骤完整日志: /tmp/run_*.log
```

耗时约 3~4 分钟。**只要这 6 项全 PASS，说明环境完全正常。**

注意第 5 项是「预期失败」：iCEstick 的 HX1K 芯片装不下 FemtoRV，报资源溢出才是对的。

---

## 5. 逐个手动跑（想看清每一步时用）

### 5.1 自己的 blink（最小闭环）

```sh
cd /path/to/myfpga
make clean
make sim          # 仿真，会自检
make lint         # Verilator 静态检查
make bit          # 综合 + 布局布线 + 打包
```

期望：

```
PASS: 20 toggles in 40 clocks (half period 2 clocks)
ICESTORM_LC: 68 / 1280
```

产物：`build/blink.bin`（32220 字节，iCEstick 可烧写的 bitstream）

看波形（没有 GTKWave 也能看）：

```sh
python3 sim/vcd2txt.py build/blink.vcd clk,led
```

```
    0         50000     100000    150000    200000
led x00000011110000111100001111000011110000111100
clk 0101010101010101010101010101010101010101010101
```

### 5.2 picorv32（RISC-V CPU 的完整指令测试）

```sh
cd vendor/picorv32
make clean
make test TOOLCHAIN_PREFIX=riscv64-unknown-elf- COMPRESSED_ISA=
```

这两个参数不是可选的：

- `TOOLCHAIN_PREFIX=` 覆盖 Makefile 里写死的 `/opt/riscv32i/bin/...`（那是要自己从源码编的工具链路径）；
- `COMPRESSED_ISA=` 关掉 R 压缩指令，因为 Debian 的 riscv 工具链没编 rv32imc 的 libgcc。

期望结尾：

```
Instruction counter .... 90838
CPI: 4.58
ALL TESTS PASSED.
```

核对没有隐藏失败：

```sh
grep -c 'OK$' /tmp/run_picorv32.log          # 76
grep -inE "error|failed" /tmp/run_picorv32.log | wc -l   # 6，全是 -Werror 参数名
```

### 5.3 picosoc（C 程序 → CPU → bitstream 全链路）

```sh
cd vendor/picorv32/picosoc
make clean
make hx8kdemo_fw.hex hx8ksim hx8kdemo.bin CROSS=riscv64-unknown-elf-
```

三步分别对应：编译 C 固件、跑整个 SoC 仿真、综合出 HX8K bitstream。

仿真的关键输出（CPU 通过 UART 打印的字符）：

```
Booting..
Press ENTER to continue..
```

这和 `firmware.c` 里 `main()` 的 `print("Booting..\n")` 逐字对应 —— 说明 C 代码
真的被编译、加载、执行了。

综合结果：

```
ICESTORM_LC: 5141 / 7680   (66%)
Max frequency: 40.92 MHz (PASS at 12.00 MHz)
```

产物：`vendor/picorv32/picosoc/hx8kdemo.bin`（135100 字节）

### 5.4 教程非门（2015 年的老项目，已修好）

```sh
cd vendor/icestick-t03-inv
make clean
make sim      # 仿真
make sint     # 综合出 bitstream
```

期望：

```
FIN de la simulacion
ICESTORM_LC: 3 / 1280
```

产物：`inv.bin`（32220 字节）

不要用 `make all` —— 教程自己的 `all` 目标引用了不存在的 `sim2/sint2`，这是上游的 bug。

### 5.5 FemtoRV（先看失败，再看成功）

```sh
cd vendor/femtosoc
make clean

make ICESTICK.synth     # 预期失败：芯片装不下
make ICEBREAKER.synth   # 预期成功：换大芯片
```

iCEstick（HX1K，1280 个逻辑单元）：

```
ICESTORM_LC: 1303 / 1280   (101%)
ICESTORM_RAM: 16 / 16      (100%)
ERROR: Failed to expand region ...
```

iCEBreaker（UP5K，5280 个逻辑单元）：

```
ICESTORM_LC: 2395 / 5280   (45%)
Timing estimate: 55.89 ns (17.89 MHz)
```

产物：`femtosoc.bin`（104090 字节）

这一对结果说明：**资源占用不是代码的固定属性**，同一份代码换芯片就完全不同。

---

## 6. 环境不匹配怎么办

### 6.1 内网机器不是 Debian 13

先看：

```sh
cat /etc/os-release
ldd --version | head -1
```

| 情况 | 能否用这套 deb | 办法 |
| --- | --- | --- |
| Debian 13 / Ubuntu 24.04+ | 可以 | 直接按上面步骤做 |
| Debian 12 / Ubuntu 22.04 | 不行（glibc 太老，会报 `GLIBC_2.xx not found`） | 见下面 6.2 |
| 其他发行版（CentOS/RHEL/麒麟等） | 不行 | 见下面 6.2 |

### 6.2 用内网 apt 源（推荐做法）

大多数内网都有 Debian/Ubuntu 镜像。把 `/etc/apt/sources.list` 指过去，然后直接：

```sh
sudo apt update
sudo apt install -y yosys iverilog nextpnr-ice40 fpga-icestorm fpga-icestorm-chipdb \
                    verilator gcc-riscv64-unknown-elf make python3
```

仓库里的 `setup.sh` 就是这条路线，装完还会补 `yosys-config`。

### 6.3 必须离线，但系统版本不同

在有网机器上按目标系统的版本重新下载一遍依赖：

```sh
# 把下面这行改成目标系统的 deb 包
apt-get download $(apt-cache depends --recurse --no-recommends --no-suggests \
  --no-conflicts --no-breaks --no-replaces --no-enhances \
  yosys iverilog nextpnr-ice40 fpga-icestorm fpga-icestorm-chipdb \
  verilator gcc-riscv64-unknown-elf make python3 \
  | grep -E '^[a-z0-9][a-z0-9+.-]*$' | sort -u)
```

⚠️ 注意 `--no-recommends` 会漏掉 `fpga-icestorm-chipdb`（它是 fpga-icestorm 的
**Recommends**）。漏了它，`icetime` 会报 `Can't find chipdb file for device 5k`。
所以我把它显式写进了包列表。

---

## 7. 我怎么确认这套包真的离线可用

不是"看着对"就交付。我在一个**干净的 Debian 13 系统**里做了验证：

```sh
# 1. 造一个干净的 Debian 13（minbase，没有 make、没有工具链）
sudo debootstrap --variant=minbase trixie /tmp/chroot http://deb.debian.org/debian

# 2. 把仓库和依赖包放进去
sudo mkdir -p /tmp/chroot/work/vendor/debs
sudo tar -C . --exclude=.git -cf - . | sudo tar -C /tmp/chroot/work -xf -
sudo tar -xzf fpga-offline-deps-debian13-amd64.tar.gz \
     -C /tmp/chroot/work/vendor/debs --strip-components=1

# 3. 断网运行（unshare -n 切断所有网络接口）
sudo mount -t proc proc /tmp/chroot/proc
sudo mount --bind /dev /tmp/chroot/dev
sudo unshare -n chroot /tmp/chroot /bin/bash -c 'cd /work && ./setup-offline.sh && ./run-all.sh'
```

结果：**6 项全 PASS，0 失败**。

这个验证过程本身抓出了两个真实问题（都已修好）：

1. `make` 不是任何工具链包的依赖，不显式安装就会 `make: not found`；
2. `fpga-icestorm-chipdb` 是 Recommends，用 `--no-recommends` 算闭包会漏掉它。

你在内网也可以自己复验离线可用性 —— 装完后执行：

```sh
sudo unshare -n ./run-all.sh
```

能跑通，就证明全程没有偷偷联网。

---

## 8. 依赖包里有什么

`vendor/debs/MANIFEST.txt` 记录了每个包的版本和 sha256。

| 工具 | 版本 | 作用 |
| --- | --- | --- |
| yosys | 0.52 | 综合（Verilog → 门级网表） |
| iverilog | 12.0 | 仿真 |
| nextpnr-ice40 | 0.7 | 布局布线 |
| fpga-icestorm | 20250207 | bitstream 打包（`icepack`）/ 烧写（`iceprog`） |
| fpga-icestorm-chipdb | 20250207 | `icetime` 用的芯片数据库 |
| verilator | 5.032 | 静态检查（lint） |
| gcc-riscv64-unknown-elf | 14.2.0 | 编译 RISC-V 固件 |
| make / python3 | - | 构建与脚本 |

没有打包 GTKWave：它会拉进 96 MB 的 GTK/字体依赖，而内网机器通常没有图形界面。
看波形用 `sim/vcd2txt.py`（纯 Python，无依赖）。

---

## 9. 常见问题

**Q: `./setup-offline.sh` 报 `离线依赖包不存在`**
A: 你只拷了 git 仓库，没拷依赖包。按第 1 节把 tar.gz 解压到 `vendor/debs/`。

**Q: apt 报 `Release file is not valid yet` 或签名错误**
A: 本地仓库用的是 `[trusted=yes]`，正常不会有签名问题；如果报错，检查
`vendor/debs/Packages` 是否生成成功（`setup-offline.sh` 第 1 步）。

**Q: `icetime: Can't find chipdb file for device 5k`**
A: 缺 `fpga-icestorm-chipdb`。`sudo apt install fpga-icestorm-chipdb`，或用
`./setup-offline.sh` 重装。

**Q: `make: not found`**
A: 缺 `make`。`sudo apt install make`。

**Q: 我想在内网机器上重新烧写 bitstream**
A: 需要 `iceprog`（已包含在 `fpga-icestorm` 包里）和一块板子：
`iceprog build/blink.bin`。iCEstick 直接插 USB 即可。

**Q: 能不能只装一部分工具？**
A: 可以。`setup-offline.sh` 里那行 `apt-get install` 改成你要的包即可，
依赖都在 `vendor/debs/` 里。
