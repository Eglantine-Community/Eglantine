#!/usr/bin/env python3
"""Plot Cell Broadband Engine benchmark results from cell_silicon_report.json.

Produces a multi-panel chart showing:
  1. W1-W4 latency comparison (5 individual runs overlaid on medians, lower is better)
     for Solver-Dispatched vs Handwritten Optimal Cell vs Naive Baseline.
  2. Companion strip: Cell cost-model predicted vs measured latency (log scale) +
     W5 native C99 runtime dispatcher PPE latency + bit-exact parity summary.
"""
import argparse
import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np


def main():
    ap = argparse.ArgumentParser(description="Plot cell_silicon_report.json")
    ap.add_argument("--report", required=True, help="Path to cell_silicon_report.json")
    ap.add_argument("--out", required=True, help="Output PNG path")
    ap.add_argument("--title", default="Cell Broadband Engine: Solver-Dispatched vs Handwritten Cell Assembly",
                    help="Chart title")
    args = ap.parse_args()

    data = json.loads(Path(args.report).read_text())
    w1 = data["w1_tiny_scalar_128b"]
    w2 = data["w2_simd_64k"]
    w3 = data["w3_simd_2m_tiled_6spu"]
    w4 = data["w4_mixed_ppu_spu_rsx"]
    w5 = data["w5_rt_dispatcher_ppe"]

    fig = plt.figure(figsize=(14, 9), dpi=240, facecolor="#111318")
    gs = fig.add_gridspec(2, 2, height_ratios=[1.25, 1.0], hspace=0.38, wspace=0.26)

    c_sol = "#38bdf8"
    c_hw = "#34d399"
    c_naive = "#f87171"
    c_pred = "#fbbf24"
    fg = "#e5e7eb"
    grid_c = "#2a2f3a"

    def style_ax(ax, title, ylabel):
        ax.set_facecolor("#181b22")
        ax.set_title(title, color=fg, fontsize=11, fontweight="bold", pad=8)
        ax.set_ylabel(ylabel, color=fg, fontsize=9.5)
        ax.tick_params(colors=fg, labelsize=8.5)
        ax.grid(axis="y", color=grid_c, linestyle="--", linewidth=0.6, alpha=0.8)
        for sp in ax.spines.values():
            sp.set_color("#374151")

    # Panel A: W1-W4 normalized to Handwritten (=1.0x) and absolute latency (log µs)
    ax1 = fig.add_subplot(gs[0, :])
    style_ax(ax1, "W1-W4 Execution Latency (lower is better, 5 interleaved runs over medians, log scale)",
             "Latency (µs, log scale)")

    labels = [
        "W1: Tiny Scalar\n128 B (:ppu)",
        "W2: 64 KiB SAXPY\n1x SPE (:spu)",
        "W3: 2 MiB Stream\n6x SPE (:spu)",
        "W4: Mixed Frame\nPPU+SPU+RSX",
    ]
    sol_runs = [np.array(w["sol_ns"]) / 1000.0 for w in (w1, w2, w3, w4)]
    hw_runs = [np.array(w["hw_ns"]) / 1000.0 for w in (w1, w2, w3, w4)]
    naive_runs = [
        np.array(w1["naive_spu_ns"]) / 1000.0,
        np.array(w2["ppu_ns"]) / 1000.0,
        np.array(w3["ppu_ns"]) / 1000.0,
        np.array(w4["naive_ns"]) / 1000.0,
    ]
    sol_med = [w["sol_med_ns"] / 1000.0 for w in (w1, w2, w3, w4)]
    hw_med = [w["hw_med_ns"] / 1000.0 for w in (w1, w2, w3, w4)]
    naive_med = [w1["naive_spu_med_ns"] / 1000.0, w2["ppu_med_ns"] / 1000.0,
                 w3["ppu_med_ns"] / 1000.0, w4["naive_med_ns"] / 1000.0]

    x = np.arange(len(labels))
    width = 0.25
    b1 = ax1.bar(x - width, sol_med, width, label="Solver-Dispatched (cellplan.lisp)", color=c_sol, alpha=0.85)
    b2 = ax1.bar(x, hw_med, width, label="Handwritten Optimal Cell Assembly", color=c_hw, alpha=0.85)
    b3 = ax1.bar(x + width, naive_med, width, label="Naive Baseline (SPU-tiny / PPU-VMX / GDDR3-RB)", color=c_naive, alpha=0.85)

    for idx in range(len(labels)):
        for off, arr in ((-width, sol_runs[idx]), (0.0, hw_runs[idx]), (width, naive_runs[idx])):
            jitter = np.linspace(-0.04, 0.04, len(arr))
            ax1.scatter(np.full(len(arr), x[idx] + off) + jitter, arr, color="#ffffff", s=16, zorder=5, alpha=0.9)
        ratio = sol_med[idx] / max(hw_med[idx], 1e-9)
        speedup = naive_med[idx] / max(sol_med[idx], 1e-9)
        y_sol = max(sol_med[idx], float(np.max(sol_runs[idx]))) * 1.25
        y_hw = max(hw_med[idx], float(np.max(hw_runs[idx]))) * 1.25
        y_naive = max(naive_med[idx], float(np.max(naive_runs[idx]))) * 1.25
        ax1.text(x[idx] - width, y_sol, f"{sol_med[idx]:.2f}µs\n({ratio:.2f}x hw)",
                 ha="center", va="bottom", color=c_sol, fontsize=7.5, fontweight="bold")
        ax1.text(x[idx], y_hw, f"{hw_med[idx]:.2f}µs",
                 ha="center", va="bottom", color=c_hw, fontsize=7.5)
        ax1.text(x[idx] + width, y_naive, f"{naive_med[idx]:.1f}µs\n({speedup:.1f}x slower)",
                 ha="center", va="bottom", color=c_naive, fontsize=7.5)

    ax1.set_yscale("log")
    ax1.set_ylim(0.18, 45000)
    ax1.set_xticks(x)
    ax1.set_xticklabels(labels)
    ax1.legend(facecolor="#181b22", edgecolor="#374151", labelcolor=fg, fontsize=8.5, loc="upper left")

    # Panel B: Companion Strip - Model-Predicted vs Measured Latency (Solver + GDDR3 Readback)
    ax2 = fig.add_subplot(gs[1, 0])
    style_ax(ax2, "Cell Cost Model Predicted vs Measured (lower is better)", "Latency (µs, log scale)")
    m_labels = ["W1 Sol", "W2 Sol", "W3 Sol\n(6x SPU)", "W4 Sol", "64 KiB\nGDDR3 RB"]
    pred_us = [w1["pred_sol_ns"] / 1000.0, w2["pred_sol_ns"] / 1000.0,
               w3["pred_sol_ns"] / 1000.0, w4["pred_sol_ns"] / 1000.0,
               w4["pred_gddr3_rb_ns"] / 1000.0]
    meas_us = [w1["sol_med_ns"] / 1000.0, w2["sol_med_ns"] / 1000.0,
               w3["sol_med_ns"] / 1000.0, w4["sol_med_ns"] / 1000.0,
               w4["gddr3_rb_64k_med_ns"] / 1000.0]
    xm = np.arange(len(m_labels))
    w_m = 0.34
    ax2.bar(xm - w_m / 2, pred_us, w_m, label="Cell Cost Model Predicted", color=c_pred, alpha=0.85)
    ax2.bar(xm + w_m / 2, meas_us, w_m, label="Measured (mftb 79.8 MHz)", color=c_sol, alpha=0.85)
    for i in range(len(m_labels)):
        err_pct = 100.0 * (pred_us[i] - meas_us[i]) / max(meas_us[i], 1e-9)
        y_top = max(pred_us[i], meas_us[i]) * 1.25
        ax2.text(xm[i], y_top, f"{err_pct:+.1f}%", ha="center", va="bottom",
                 color=fg, fontsize=7.5, fontweight="bold")
    ax2.set_yscale("log")
    ax2.set_ylim(0.08, 45000)
    ax2.set_xticks(xm)
    ax2.set_xticklabels(m_labels)
    ax2.legend(facecolor="#181b22", edgecolor="#374151", labelcolor=fg, fontsize=8)

    # Panel C: Companion Strip - W5 Native C99 Dispatcher PPE Latency + Bandwidth & Parity Strip
    ax3 = fig.add_subplot(gs[1, 1])
    style_ax(ax3, "W5 Native C99 Runtime Dispatcher on PPE (lower is better)", "Latency (ns)")
    d_labels = ["cell-rt-pick-domain\n(single op)", "cell-rt-solve-dag\n(6-op Cell frame)"]
    d_runs = [np.array(w5["pick_domain_ns"]), np.array(w5["solve_dag_ns"])]
    d_med = [w5["pick_domain_med_ns"], w5["solve_dag_med_ns"]]
    xd = np.arange(len(d_labels))
    ax3.bar(xd, d_med, 0.45, color=["#a78bfa", "#f472b6"], alpha=0.85)
    for i in range(2):
        jitter = np.linspace(-0.08, 0.08, len(d_runs[i]))
        ax3.scatter(np.full(len(d_runs[i]), xd[i]) + jitter, d_runs[i], color="#ffffff", s=18, zorder=5)
        y_lbl = max(d_med[i], float(np.max(d_runs[i]))) + max(d_med) * 0.045
        ax3.text(xd[i], y_lbl, f"{d_med[i]:.1f} ns", ha="center", va="bottom",
                 color=fg, fontsize=8.5, fontweight="bold")
    ax3.set_xticks(xd)
    ax3.set_xticklabels(d_labels)
    ax3.set_ylim(0, max(d_med) * 1.32)

    parity_ok = (w1["parity_hw"] and w1["parity_spu"] and w2["parity_hw"] and w2["parity_ppu"]
                 and w3["parity_hw"] and w3["parity_ppu"] and w4["parity"] and w5["verify_all_19_ok"])
    footer = (
        f"Parity: {'100% BIT-EXACT (W1-W4 + W5 19/19)' if parity_ok else 'CHECK PARITY'}  |  "
        f"W3 6x SPU XDR BW: Sol {w3['sol_gbps']:.2f} GB/s vs HW {w3['hw_gbps']:.2f} GB/s vs PPU {w3['ppu_gbps']:.2f} GB/s  |  "
        f"PPU 64 KiB GDDR3 Readback: {w4['gddr3_rb_mbps']:.1f} MB/s  |  "
        f"Timebase: {data['timebase_hz'] / 1e6:.2f} MHz"
    )
    fig.suptitle(args.title, color=fg, fontsize=13.5, fontweight="bold", y=0.97)
    fig.text(0.5, 0.015, footer, ha="center", color="#9ca3af", fontsize=8.5)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(out_path, dpi=240, facecolor=fig.get_facecolor())
    print(f"Saved chart to {out_path}")


if __name__ == "__main__":
    main()
