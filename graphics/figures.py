"""Draw figures/pointing.png and figures/saturation.png from results/. Run main.m first."""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
BLUE, ORANGE, GREEN, GREY = "#0B5FA5", "#C4520A", "#1B7F5C", "#6B6B6B"
plt.rcParams.update({
    "font.size": 9, "axes.titlesize": 9, "xtick.labelsize": 8, "ytick.labelsize": 8, "legend.fontsize": 8,
    "axes.titlelocation": "left", "axes.spines.top": False, "axes.spines.right": False, "axes.linewidth": 0.8,
    "legend.frameon": False, "savefig.dpi": 220,
})


def table(name):
    return np.genfromtxt(ROOT / "results" / name, delimiter=",", names=True)


def pointing():
    """Error on each axis and electrical power during the turn."""
    pd, ff = table("turn_pd.csv"), table("turn_feedforward.csv")
    fig, ax = plt.subplots(1, 3, figsize=(7.2, 2.7), layout="constrained")
    for a, r, name in ((ax[0], pd, "PD controller"), (ax[1], ff, "PD and feed-forward")):
        for axis, col, ls in (("pitch", BLUE, "-"), ("roll", ORANGE, "--"), ("yaw", GREEN, "-.")):
            a.plot(r["t_s"], r[f"{axis}_arcsec"], ls, color=col, lw=1.5, label=axis)
        a.axhspan(-4, 4, color="k", alpha=0.08, lw=0)
        a.set(title=name, xlim=(0, 300), ylim=(-6, 16), xlabel="time [s]", xticks=(0, 100, 200, 300))
    ax[0].set_ylabel("attitude error [arcsec]")
    ax[1].legend(loc="upper right", handlelength=2.4)
    ax[1].text(290, -5.2, "band: tolerance", ha="right", color=GREY, fontsize=8)
    for k, col, ls in ((1, ORANGE, "--"), (2, BLUE, "-"), (3, GREEN, "-.")):
        ax[2].plot(pd["t_s"], pd[f"P{k}_W"], ls, color=col, lw=1.5, label=f"wheel {k}")
    ax[2].axhline(29, color=GREY, ls="--", lw=1.1)
    ax[2].text(39.5, 30.3, "limit 29 W", ha="right", color=GREY, fontsize=8)
    ax[2].set(title="Motor power, first 40 s", xlim=(0, 40), ylim=(-16, 35), xlabel="time [s]", ylabel="power [W]")
    ax[2].legend(loc="center right", handlelength=2.4)
    for a in ax:
        a.grid(axis="y", color="#E4E4E4", lw=0.7)
        a.set_axisbelow(True)
    return fig


def saturation():
    """Wheel speeds until the first wheel reaches 4000 rpm."""
    fig, ax = plt.subplots(2, 1, figsize=(7.2, 4.4), layout="constrained")
    cases = ((ax[0], "wheels_array_to_sun.csv", 3600, "h", "Array fixed to the Sun line"),
             (ax[1], "wheels_array_to_body.csv", 86400, "days", "Array fixed to the spacecraft"))
    for a, name, unit, label, title in cases:
        r = table(name)
        w = np.column_stack([r[f"w{k}_rpm"] for k in (1, 2, 3)])
        end = np.argmax(np.abs(w).max(1) >= 4000)
        t = r["t_s"] / unit
        for k, (col, ls) in enumerate(((BLUE, "-"), (ORANGE, "-"), (GREEN, "-"))):
            a.plot(t[: end + 1], w[: end + 1, k], ls, color=col, lw=1.5 if unit == 3600 else 0.7, label=f"wheel {k + 1}")
        a.plot(t[end], w[end, 1], "o", color=ORANGE, ms=6)
        value = f"{t[end]:.1f} {label}"
        a.annotate(f"wheel 2 at the limit\nafter {value}", (t[end], w[end, 1]), (9, 7), textcoords="offset points", fontsize=8)
        for s in (4000, -4000):
            a.axhline(s, color=GREY, ls="--", lw=1.1)
        a.set(title=title, ylabel="wheel speed [rpm]", xlabel=f"time [{label}]", ylim=(-4700, 4700), yticks=(-4000, -2000, 0, 2000, 4000),
              xlim=(0, t[end] * 1.19))
        a.grid(axis="y", color="#E4E4E4", lw=0.7)
        a.set_axisbelow(True)
    handles = ax[0].get_legend_handles_labels()
    ax[0].legend(*handles, loc="center right", handlelength=1.8)
    return fig


if __name__ == "__main__":
    (ROOT / "figures").mkdir(exist_ok=True)
    pointing().savefig(ROOT / "figures" / "pointing.png")
    saturation().savefig(ROOT / "figures" / "saturation.png")
