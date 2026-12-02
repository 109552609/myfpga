#!/usr/bin/env python3
"""Render a VCD file as an ASCII waveform (handy on headless machines).
把 VCD 波形文件渲染成 ASCII 波形（适合没有图形界面的服务器）。

usage: vcd2txt.py dump.vcd [signal1,signal2,...]
用法: vcd2txt.py 波形.vcd [信号1,信号2,...]

1-bit signals are drawn as 1/0; multi-bit signals as their low hex digit.
A '|' (or '*') marks a column in which the value changed more than once.
单比特信号画成 1/0；多比特信号画成其最低位十六进制数字。
'|'（或 '*'）表示该列内信号变化了不止一次（一列装不下细节）。
"""

import sys

MAX_COLS = 160   # Width limit of the rendered plot. 渲染宽度上限（列）。


def parse_vcd(path):
    """Parse a VCD file into (timescale, signal names, change events).
    解析 VCD 文件，返回（时间单位、信号名表、变化事件表）。"""
    tokens = open(path).read().split()
    timescale = ""
    names, events = {}, []
    time = 0
    i = 0

    while i < len(tokens):
        tok = tokens[i]
        if tok == "$timescale":
            # Collect the time unit string, e.g. "1ns". 收集时间单位，如 "1ns"。
            parts = []
            i += 1
            while tokens[i] != "$end":
                parts.append(tokens[i])
                i += 1
            timescale = "".join(parts)
        elif tok == "$var":
            # $var <type> <width> <id> <name> $end
            # 记录：标识符 -> (信号名, 位宽)。
            names[tokens[i + 3]] = (tokens[i + 4], int(tokens[i + 2]))
            i += 4
            while tokens[i] != "$end":
                i += 1
        elif tok in ("$dumpvars", "$dumpall", "$dumpon", "$dumpoff"):
            pass
        elif tok.startswith("$"):
            # Skip any other directive up to its $end. 跳过其他指令直到 $end。
            while tokens[i] != "$end":
                i += 1
        elif tok.startswith("#"):
            # Time stamp: #<number>. 时间戳。
            time = int(tok[1:])
        elif tok[0] in "01xzXZ":
            # Single-bit change: "0!", "1#", "x$" ... 单比特变化。
            events.append((time, tok[1:], tok[0].lower()))
        elif tok[0] in "bB":
            # Multi-bit change: "b1010 !" ... 多比特变化。
            events.append((time, tokens[i + 1], tok[1:].lower()))
            i += 1
        i += 1

    return timescale, names, events


def char_for(value, width):
    """Pick the character that represents one sample. 选出代表一次采样的字符。"""
    if value is None:
        return "."                      # No value yet. 尚无取值。
    if width == 1:
        return value[-1] if value.startswith("b") else value[0]
    if value.startswith("b"):
        try:
            # Multi-bit: show the lowest hex digit. 多比特：显示最低位十六进制。
            return "0123456789abcdef"[int(value[1:], 2) & 0xF]
        except ValueError:
            return "x"                  # Contains x/z. 含未知位。
    return value[0]


def main():
    if len(sys.argv) < 2:
        print(__doc__.strip())
        return 1

    path = sys.argv[1]
    wanted = sys.argv[2].split(",") if len(sys.argv) > 2 else None

    timescale, names, events = parse_vcd(path)
    if not events:
        print("no signal activity found")   # 文件里没有任何信号变化。
        return 1

    # Choose a column width so the whole run fits in MAX_COLS columns.
    # 选择列宽，使整段仿真能塞进 MAX_COLS 列。
    end = max(t for t, _, _ in events)
    stamps = sorted({t for t, _, _ in events})
    base = min((b - a for a, b in zip(stamps, stamps[1:])), default=1)
    step = base
    while end // step + 1 > MAX_COLS:
        step += base

    selected = [i for i in names if not names[i][0].startswith("#")]
    if wanted:
        # Filter by short name ("led"). A testbench and the DUT it instantiates
        # often declare the same names, so keep only the first (outermost) match.
        # 按短名（如 led）筛选。测试平台和它例化的 DUT 常有同名信号，
        # 这里只保留最先出现的那个（即最外层的）。
        seen = set()
        picked = []
        for i in selected:
            short = names[i][0].split(".")[-1]
            if short in wanted and short not in seen:
                seen.add(short)
                picked.append(i)
        selected = picked

    series = {}
    for ident in selected:
        evs = [(t, v) for t, i, v in events if i == ident]
        if evs:
            series[ident] = evs

    times = list(range(0, end + 1, step))
    label_width = max(len(names[i][0].split(".")[-1]) for i in series) + 1

    # Pick a readable time unit: GHDL dumps in fs, which prints as huge numbers.
    # 选择易读的时间单位：GHDL 默认用 fs，直接打印数字会很长。
    unit, div = timescale, 1
    for name, factor in (("s", 10**15), ("ms", 10**12), ("us", 10**9),
                         ("ns", 10**6), ("ps", 10**3)):
        if timescale == "1fs" and step % factor == 0 and step // factor >= 1:
            unit, div = name, factor
            break

    # Time axis: print the time every 10 columns. 时间轴：每 10 列标一次时间。
    axis = [" "] * len(times)
    for col in range(0, len(times), 10):
        for k, ch in enumerate(str(times[col] // div)[:10]):
            if col + k < len(axis):     # Last label may not fit. 最后一个时间标签可能越界。
                axis[col + k] = ch

    print(f"{path}   timescale {timescale}, 1 column = {step // div} {unit}")
    print(" " * label_width + "".join(axis))

    for ident, evs in series.items():
        name, width = names[ident]
        row = name.split(".")[-1].ljust(label_width)
        idx, cur = 0, None
        for t in times:
            changed = False
            # Consume every change that falls inside this column.
            # 吃掉落在本列时间窗内的所有变化。
            while idx < len(evs) and evs[idx][0] < t + step:
                if evs[idx][0] > t:
                    changed = True
                cur = evs[idx][1]
                idx += 1
            row += ("|" if width == 1 else "*") if changed else char_for(cur, width)
        print(row)

    if any(names[i][1] > 1 for i in series):
        print("\nmulti-bit signals show the low hex digit")
    return 0


if __name__ == "__main__":
    sys.exit(main())
