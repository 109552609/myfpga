#!/usr/bin/env python3
"""Render a VCD file as an ASCII waveform (handy on headless machines).

usage: vcd2txt.py dump.vcd [signal1,signal2,...]

1-bit signals are drawn as 1/0; multi-bit signals as their low hex digit.
A '|' (or '*') marks a column in which the value changed more than once.
"""

import sys

MAX_COLS = 160


def parse_vcd(path):
    tokens = open(path).read().split()
    timescale = ""
    names, events = {}, []
    time = 0
    i = 0

    while i < len(tokens):
        tok = tokens[i]
        if tok == "$timescale":
            parts = []
            i += 1
            while tokens[i] != "$end":
                parts.append(tokens[i])
                i += 1
            timescale = "".join(parts)
        elif tok == "$var":
            names[tokens[i + 3]] = (tokens[i + 4], int(tokens[i + 2]))
            i += 4
            while tokens[i] != "$end":
                i += 1
        elif tok in ("$dumpvars", "$dumpall", "$dumpon", "$dumpoff"):
            pass
        elif tok.startswith("$"):
            while tokens[i] != "$end":
                i += 1
        elif tok.startswith("#"):
            time = int(tok[1:])
        elif tok[0] in "01xzXZ":
            events.append((time, tok[1:], tok[0].lower()))
        elif tok[0] in "bB":
            events.append((time, tokens[i + 1], tok[1:].lower()))
            i += 1
        i += 1

    return timescale, names, events


def char_for(value, width):
    if value is None:
        return "."
    if width == 1:
        return value[-1] if value.startswith("b") else value[0]
    if value.startswith("b"):
        try:
            return "0123456789abcdef"[int(value[1:], 2) & 0xF]
        except ValueError:
            return "x"
    return value[0]


def main():
    if len(sys.argv) < 2:
        print(__doc__.strip())
        return 1

    path = sys.argv[1]
    wanted = sys.argv[2].split(",") if len(sys.argv) > 2 else None

    timescale, names, events = parse_vcd(path)
    if not events:
        print("no signal activity found")
        return 1

    end = max(t for t, _, _ in events)
    stamps = sorted({t for t, _, _ in events})
    base = min((b - a for a, b in zip(stamps, stamps[1:])), default=1)
    step = base
    while end // step + 1 > MAX_COLS:
        step += base

    selected = [i for i in names if not names[i][0].startswith("#")]
    if wanted:
        selected = [i for i in selected
                    if names[i][0].split(".")[-1] in wanted or names[i][0] in wanted]

    series = {}
    for ident in selected:
        evs = [(t, v) for t, i, v in events if i == ident]
        if evs:
            series[ident] = evs

    times = list(range(0, end + 1, step))
    label_width = max(len(names[i][0].split(".")[-1]) for i in series) + 1

    axis = [" "] * len(times)
    for col in range(0, len(times), 10):
        for k, ch in enumerate(str(times[col])[:10]):
            axis[col + k] = ch

    print(f"{path}   timescale {timescale}, 1 column = {step} {timescale}")
    print(" " * label_width + "".join(axis))

    for ident, evs in series.items():
        name, width = names[ident]
        row = name.split(".")[-1].ljust(label_width)
        idx, cur = 0, None
        for t in times:
            changed = False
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
