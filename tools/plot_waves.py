#!/usr/bin/env python3
"""Draw report waveforms from the Icarus VCD files (run sim/run_all.sh first).  Usage: python3 tools/plot_waves.py"""
import sys, os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from vcdvcd import VCDVCD

BUILD = os.path.join(os.path.dirname(__file__), "..", "build")
OUT = os.path.join(os.path.dirname(__file__), "..", "docs", "figures")
os.makedirs(OUT, exist_ok=True)


def sig(vcd, name):
    for ref in vcd.references_to_ids:
        if ref == name or ref.endswith("." + name):
            return vcd[ref].tv
    raise KeyError(name)


def val(v):
    try:
        return int(v, 2)
    except ValueError:
        return None


def steps(tv, t_end):
    xs, ys = [], []
    for t, v in tv:
        xs.append(t / 1000.0); ys.append(val(v))     # ps -> ns
    xs.append(t_end / 1000.0); ys.append(ys[-1])
    return xs, ys


def plot(vcd_file, rows, title, out, t0=0, t1=None, fmt_hex=()):
    vcd = VCDVCD(os.path.join(BUILD, vcd_file))
    t_end = vcd.endtime
    t1 = t1 or t_end / 1000.0
    fig, axes = plt.subplots(len(rows), 1, figsize=(10, 1.15 * len(rows) + 0.6), sharex=True)
    for ax, (label, name, kind) in zip(axes, rows):
        xs, ys = steps(sig(vcd, name), t_end)
        if kind == "bit":
            ax.step(xs, [0 if y is None else y for y in ys], where="post", color="#1a7f37", lw=1.4)
            ax.set_ylim(-0.2, 1.3); ax.set_yticks([0, 1])
        else:
            # bus: draw as step trace of the numeric value, annotate value changes
            ax.step(xs, [0 if y is None else y for y in ys], where="post", color="#0b5cad", lw=1.4)
            nchg = sum(1 for x, y in zip(xs, ys) if t0 <= x <= t1)
            last = None if nchg <= 28 else 10**12     # too busy to label every value
            for x, y in zip(xs, ys):
                if last == 10**12 or y is None or y == last or not (t0 <= x <= t1):
                    continue
                if last is not None or True:
                    txt = f"{y:#x}" if (name in fmt_hex or kind == "hex") else str(y)
                    ax.annotate(txt, (x, y), textcoords="offset points", xytext=(2, 3), fontsize=6.5, color="#333")
                last = y
            lo = min(y for y in ys if y is not None); hi = max(y for y in ys if y is not None)
            pad = max(1, (hi - lo) * 0.25); ax.set_ylim(lo - pad, hi + pad * 1.6)
        ax.set_ylabel(label, rotation=0, ha="right", va="center", fontsize=8)
        ax.tick_params(labelsize=7); ax.grid(alpha=0.25)
        ax.set_xlim(t0, t1)
    axes[-1].set_xlabel("time (ns)", fontsize=8)
    fig.suptitle(title, fontsize=10, fontweight="bold")
    fig.tight_layout(rect=(0, 0, 1, 0.96))
    fig.savefig(os.path.join(OUT, out), dpi=200)
    plt.close(fig)
    print("wrote", out)


plot("tb_task1.vcd",
     [("rst", "tb_task1.rst", "bit"),
      ("sw[15:0]", "tb_task1.sw[15:0]", "bus"), ("leds[15:0]", "tb_task1.leds[15:0]", "bus")],
     "Task 1: Lab 10 FSM on the extended processor (simulation image)", "wave_task1.png", t0=0, t1=2400)

plot("tb_isa.vcd",
     [("pc", "tb_isa.pc[31:0]", "hex"), ("x5 (lui)", "tb_isa.x5_t0[31:0]", "hex"),
      ("x6 (ori)", "tb_isa.x6_t1[31:0]", "hex"), ("x7 (lui)", "tb_isa.x7_t2[31:0]", "hex"),
      ("a0 = passed", "tb_isa.x10_a0[31:0]", "bus"), ("a1 = fail code", "tb_isa.x11_a1[31:0]", "bus")],
     "Instruction self-test: lui, ori, blt, bge, bne, jal, jalr, stack", "wave_isa.png",
     t0=0, t1=760, fmt_hex=("tb_isa.pc[31:0]",))

plot("tb_task2_wave.vcd",
     [("sw[15:0]", "tb_task2_wave.sw[15:0]", "bus"), ("leds[15:0]", "tb_task2_wave.leds[15:0]", "bus"),
      ("pc", "tb_task2_wave.pc[31:0]", "hex"), ("sp (x2)", "tb_task2_wave.sp[31:0]", "bus"),
      ("a0 (x10)", "tb_task2_wave.a0[31:0]", "bus")],
     "Task 2a: recursive Fibonacci with stack, switches = 6 (LEDs show 6, then fib(6) = 8)", "wave_task2.png", t0=0, t1=4800)

plot("tb_task2_arith_wave.vcd",
     [("sw[15:0]", "tb_task2_arith_wave.sw[15:0]", "hex"), ("leds[15:0]", "tb_task2_arith_wave.leds[15:0]", "bus"),
      ("pc", "tb_task2_arith_wave.pc[31:0]", "hex"), ("sp (x2)", "tb_task2_arith_wave.sp[31:0]", "bus"),
      ("term s0", "tb_task2_arith_wave.term[31:0]", "bus"), ("i s3", "tb_task2_arith_wave.i[31:0]", "bus"),
      ("sum s4", "tb_task2_arith_wave.sum[31:0]", "bus")],
     "Task 2a: arithmetic sequence, switches = 0x8543 (a=3, d=4, n=5): LEDs 3,7,11,15,19, sum 55, 0xA5A5",
     "wave_task2_arith.png", t0=0, t1=3000, fmt_hex=("tb_task2_arith_wave.leds[15:0]",))
