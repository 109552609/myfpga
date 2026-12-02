# tools/vscode — 离线插件包

内网机器打不开 VSCode 插件市场，所以插件安装包（`.vsix`）直接放进仓库，
和 `vendor/debs/` 的离线依赖包是一个思路：**一次下载，全部带走**。

| 文件 | 版本 | 体积 | 最低 VSCode | 作用 |
| --- | --- | --- | --- | --- |
| `teroshdl-7.0.3.vsix` | 7.0.3 | 69 MB | 1.74 | 主力：VHDL/Verilog 高亮、补全、诊断、层次图、FSM 图、调仿真器 |
| `lramseyer.vaporview-1.6.1.vsix` | 1.6.1 | 1.2 MB | 1.102 | 在编辑器里直接看波形（VCD / FST / GHW） |
| `mshr-h.VerilogHDL-1.29.1.vsix` | 1.29.1 | 0.9 MB | 1.107 | Verilog/SystemVerilog 支持，可接 iverilog/verilator/yosys 做 lint |
| `Vinrobot.vhdl-formatter-1.0.5.vsix` | 1.0.5 | 13 KB | 1.25 | 格式化 VHDL（`Shift+Alt+F`） |

sha256：

```
06ddf589ad17e2c4107d112af0f3d5106b7fa067bf3a86f4c906d89303514ac9  teroshdl-7.0.3.vsix
cbc3134ba092eb3feaac215bfa06950d97253755916b075e6f766a0d8c49bcd1  lramseyer.vaporview-1.6.1.vsix
eb7f4a046cd579e92247bc05b6e2fcff14fd6b7f8703a748a3e22a1d44b86a32  mshr-h.VerilogHDL-1.29.1.vsix
0b6ea36b5f38c4b1b4945216576d6550719108b1160ee680c6371e89464c78ec  Vinrobot.vhdl-formatter-1.0.5.vsix
```

## 一键安装

```sh
./tools/vscode/install-extensions.sh          # 自动找 code / code-server / codium
./tools/vscode/install-extensions.sh --list   # 只看清单，不安装
```

指定具体的编辑器（例如 code-server 带自定义数据目录）：

```sh
./tools/vscode/install-extensions.sh /openhands/.code-server/bin/code-server \
    --user-data-dir ~/.local/share/openhands-code-server/60001
```

装完在编辑器里执行：命令面板（`Ctrl+Shift+P`）→ `Developer: Reload Window`。

不用命令行也行：扩展面板右上角 `...` → `Install from VSIX...` → 逐个选中。

## 为什么 VSCode 默认不高亮 VHDL

VSCode 内置**不支持 VHDL**。不装扩展时 `.vhd` 按纯文本打开，没有任何着色——
这是"关键字不高亮"最常见的原因，不是配置坏了。

TerosHDL 注册了 `vhdl`、`verilog`、`systemverilog` 三种语言，并且把语言服务器
`vhdl_ls 0.84.0` 的 Linux 二进制（静态链接，8 MB）**打包在安装包里**，
所以内网离线装完就能补全和报错，不需要联网下载任何东西。

仓库里的 `.vscode/settings.json` 已把 `.vhd/.vhdl/.vho` 关联到 `vhdl` 语言，
`.vscode/extensions.json` 已把插件列为推荐扩展。

## 接上 GHDL

命令面板 → `TerosHDL: Tool Manager` → GHDL 路径填 `/usr/bin/ghdl`
（`setup-offline.sh` 已经装好 GHDL 5.0.1）。

不想点按钮就用命令行，本仓库已经封装好：

```sh
make vhdl        # GHDL 分析 + 细化 + 仿真
make vhdl-wave   # 导出 VCD；有显示器开 GTKWave，否则打印 ASCII 波形
```

用 vaporview 看波形：`make vhdl-wave` 生成 `vhdl/blink_tb.vcd` 后，
在侧边栏点开这个文件即可。GHDL 加 `--wave=xxx.ghw` 也能生成 GHW，同样能开。

## 关于重叠

TerosHDL 和 mshr-h.VerilogHDL **注册了相同的语法作用域**（`source.verilog`、
`source.systemverilog`、`source.vhdl`）。两个同时装通常没事，但如果 Verilog
高亮出现异常，禁用其中一个即可（TerosHDL 功能更全，一般保留它）。
