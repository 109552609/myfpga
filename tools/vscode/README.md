# tools/vscode — 离线安装的编辑器插件

内网机器打不开 VSCode 插件市场，所以把 TerosHDL 的安装包（`.vsix`）放在仓库里，
和 `vendor/debs/` 的离线依赖包是一个思路：**一次下载，全部带走**。

| 文件 | 版本 | 大小 | sha256 |
| --- | --- | --- | --- |
| `teroshdl-7.0.3.vsix` | 7.0.3 | 69 MB | `06ddf589ad17e2c4107d112af0f3d5106b7fa067bf3a86f4c906d89303514ac9` |

来源：VSCode Marketplace，扩展 ID `teros-technology.teroshdl`。
要求 VSCode **1.74.0 或更新**（`engines.vscode: ^1.74.0`）；版本太旧会提示装不上，
先把 VSCode 升级到内网允许的最新版。

## 安装

图形界面：扩展面板右上角 `...` → `Install from VSIX...` → 选中本文件。

命令行：

```sh
code --install-extension tools/vscode/teroshdl-7.0.3.vsix
```

装完重启 VSCode。打开 `vhdl/blink.vhd`，右下角语言模式应显示 `VHDL`，
关键字有颜色。

## 它能干什么

| 功能 | 说明 |
| --- | --- |
| 语法高亮 | 注册了 `vhdl`、`verilog`、`systemverilog` 三种语言 |
| 补全 / 跳转 / 报错 | 内置 VHDL-LS 语言服务器 |
| 层次图、状态机图 | 可视化模块依赖和 FSM |
| 调用仿真器 | 配好后可以点按钮跑 GHDL / ModelSim / Vivado |

## 接上 GHDL

命令面板（`Ctrl+Shift+P`）→ `TerosHDL: Tool Manager` → 把 GHDL 路径填成
`/usr/bin/ghdl`。`setup-offline.sh` 已经装好 GHDL 5.0.1。

不想点按钮的话，本仓库直接有命令行入口：

```sh
make vhdl        # GHDL 分析 + 细化 + 仿真
make vhdl-wave   # 导出 VCD 并显示波形
```

## 为什么要装这个

VSCode 内置**不支持 VHDL**。不装扩展时 `.vhd` 文件按纯文本打开，没有任何着色——
这是"关键字不高亮"最常见的原因，不是配置坏了。

仓库里的 `.vscode/settings.json` 已经写好文件关联，`.vscode/extensions.json`
已经把 TerosHDL 列为推荐扩展（打开仓库时 VSCode 会提示安装）。
