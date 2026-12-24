"""Draw figures/wheels.gif and figures/turn.gif from results/. Run main.m first. Needs ffmpeg."""

import math
import sys
from pathlib import Path

import numpy as np
from stage import *

ROOT = Path(__file__).resolve().parent.parent
FIGURES = ROOT / "figures"
R, ORBIT = 2440.0, 3430.0                        # Mercury and the orbit, km
RATE = math.sqrt(22032.0 / ORBIT**3)             # rad/s
WHEEL = [BLUE, ORANGE, AQUA]
LIMIT = 4000.0


def table(name):
    return np.genfromtxt(ROOT / "results" / name, delimiter=",", names=True)


def unit(deg):
    return np.array([math.cos(math.radians(deg)), math.sin(math.radians(deg))])


def torque_arrow(g, x, y, value, radius=27, largest=5.7e-4):
    """Curved arrow around the spacecraft. value: torque about the body y axis, positive is clockwise here."""
    sweep = 250 * abs(value) / largest
    if sweep < 12:
        return
    way = 1 if value > 0 else -1                           # screen angles grow clockwise
    a = np.radians(-90 + way * np.linspace(-sweep / 2, sweep / 2, 40))
    p = np.column_stack([x + radius * np.cos(a), y + radius * np.sin(a)])
    g.line(p[:-3], SUN, 2.6)
    back = p[-1] - p[-5]
    n = back / np.hypot(*back)
    side = np.array([-n[1], n[0]])
    g.polygon([p[-1] + 3 * n, p[-1] - 6 * n + 5 * side, p[-1] - 6 * n - 5 * side], SUN)


def legend(g, x, y, names):
    for name, col in zip(names, WHEEL):
        g.rect(x, y - 9, 10, 10, col, radius=2)
        x += 15 + g.text(x + 15, y, name, 12, SOFT) + 14


def wheels(stills=None):
    """Seventeen hours of nadir pointing with the array fixed to the Sun line and to the body."""
    W, H = 880, 616
    runs = [table("wheels_array_to_sun.csv"), table("wheels_array_to_body.csv")]
    title = ["Solar array fixed to the Sun line", "Solar array fixed to the spacecraft"]
    note = ["the torque never changes direction", "the torque changes direction twice per orbit"]
    speed = [np.column_stack([r[f"w{k}_rpm"] for k in (1, 2, 3)]) for r in runs]
    full = [np.argmax(np.abs(s).max(1) >= LIMIT) if (np.abs(s).max(1) >= LIMIT).any() else len(s) - 1 for s in speed]
    box = [(12, 76, 422, 326), (446, 76, 422, 326)]
    charts = [Chart((78, 458, 340, 112), (0, 17), (-4600, 4600)), Chart((512, 458, 340, 112), (0, 17), (-4600, 4600))]
    scale = 0.0290
    centre = [np.array([b[0] + 196.0, b[1] + 176.0]) for b in box]
    planet = mercury(round(R * scale), 0)

    g = Canvas(W, H)
    g.text(22, 34, "Sunlight on the array, momentum in the wheels", 17, INK, bold=True)
    for k, b in enumerate(box):
        c = centre[k]
        g.rect(*b, "#141c2d", radius=6)
        g.clip(*b)
        g.rect(b[0], c[1] - R * scale, c[0] - b[0], 2 * R * scale, "#000000", 0.42)
        g.circle(*c, ORBIT * scale, AXIS, 1.2)
        g.image(planet, *(c - round(R * scale) - 1))
        for j in range(3):
            g.arrow(b[0] + 408, c[1] - 20 + 20 * j, b[0] + 362, c[1] - 20 + 20 * j, SUN, 2, 8)
        g.unclip()
        g.text(b[0] + 408, c[1] + 42, "sunlight", 12, SOFT, 1)
        g.text(b[0] + 10, c[1] + 4, "shadow", 12, SOFT)
        g.text(b[0] + 14, b[1] + 23, title[k], 13, INK, bold=True)
        g.text(b[0] + 14, b[1] + b[3] - 13, note[k], 12, SOFT)
        ch = charts[k]
        ch.axes(g, [(h, str(h)) for h in range(0, 17, 4)], [(-4000, "-4000"), (0, "0"), (4000, "4000")], "Wheel speed [rpm]", "time [h]")
        for s in (1, -1):
            g.line(ch.points([0, 17], [s * LIMIT] * 2), SOFT, 1.5, dash=[6, 4])
        legend(g, ch.box[0] + 134, ch.box[1] - 10, ("wheel 1", "wheel 2", "wheel 3"))
    base = g

    times = np.arange(0, 17 * 3600 + 1, 204.0)
    chosen = times if stills is None else np.asarray(stills, float)
    for now in chosen:
        g = Canvas(W, H, base)
        g.text(22, 56, f"{int(now // 3600)} h {int(now % 3600 // 60):02d} min", 13, SOFT)
        for k, b in enumerate(box):
            r = runs[k]
            stop = r["t_s"][full[k]] if np.abs(speed[k][full[k]]).max() >= LIMIT else 1e12
            t = min(now, stop)
            phi = math.degrees(RATE * t)
            s = centre[k] + ORBIT * scale * unit(phi) * [1, -1]
            lit = not (math.cos(math.radians(phi)) < 0 and abs(math.sin(math.radians(phi))) * ORBIT < R)
            psi = -120 if k == 0 else phi - 10
            arm = math.sin(math.radians(psi))
            torque = -2 * 1371 / 299792458 / 0.41**2 * 8 * 1.3 * arm * abs(arm) * lit
            spacecraft(g, *s, phi + 90, psi, 0.95, wings=1, colour="#dfe5ee" if lit else "#7c879c")
            torque_arrow(g, *s, torque)
            i = r["t_s"] <= t
            ch = charts[k]
            for w in range(3):
                q = ch.points(r["t_s"][i] / 3600, speed[k][i, w])
                g.line(q, WHEEL[w], 2)
                g.dot(*q[-1], 3.5, WHEEL[w], ring=BACK)
            if now >= stop:
                g.text(b[0] + b[2] - 14, b[1] + b[3] - 34, "wheel 2 at its limit after", 12, SOFT, 1)
                g.text(b[0] + b[2] - 14, b[1] + b[3] - 13, "16.2 hours", 17, INK, 1, bold=True)
            elif now >= times[-1] - 1:
                g.text(b[0] + b[2] - 14, b[1] + b[3] - 34, "limit reached after", 12, SOFT, 1)
                g.text(b[0] + b[2] - 14, b[1] + b[3] - 13, "12.3 days", 17, INK, 1, bold=True)
        yield g.frame()


def turn(stills=None):
    """The first 140 s: the spacecraft starts at rest while the direction to Mercury's centre keeps turning."""
    W, H = 880, 480
    r = table("turn_pd.csv")
    t = r["t_s"]
    pitch = r["pitch_arcsec"]
    error = np.max(np.abs(np.column_stack([r[f"{a}_arcsec"] for a in ("roll", "pitch", "yaw")])), axis=1)
    speed = np.column_stack([r[f"w{k}_rpm"] for k in (1, 2, 3)])
    torque = np.column_stack([r[f"T{k}_Nm"] for k in (1, 2, 3)])
    settled = t[np.flatnonzero(error > 4)[-1]]
    angle = np.cumsum(speed, 0) * 0.022                    # slowed down, so that the eye can follow
    ch1 = Chart((560, 88, 296, 150), (0, 140), (1, 3000), log=True)
    ch2 = Chart((560, 304, 296, 118), (0, 140), (-0.62, 0.62))
    s = np.array([216.0, 176.0])
    zoom = 60

    g = Canvas(W, H)
    g.text(22, 34, "Turning to nadir pointing", 17, INK, bold=True)
    limb = mercury(560, 90, seed=7, rows=50)            # the Sun is overhead
    g.clip(0, 0, 440, 350)
    g.image(limb, s[0] - 561, 306)
    g.rect(0, 300, 470, 60, BACK, 0.35)
    g.unclip()
    g.rect(0, 350, 470, H - 350, BACK)
    ch1.axes(g, [(v, str(v)) for v in range(0, 141, 20)], [(1, "1"), (10, "10"), (100, "100"), (1000, "1000")],
             "Largest attitude error [arcsec]")
    g.line(ch1.points([0, 140], [4, 4]), SOFT, 1.5, dash=[6, 4])
    g.text(ch1.box[0] + 6, float(ch1.y(4)) - 6, "tolerance 4", 11, SOFT)
    ch2.axes(g, [(v, str(v)) for v in range(0, 141, 20)], [(-0.5, "-0.5"), (0, "0"), (0.5, "0.5")], "Wheel torque [Nm]", "time [s]")
    legend(g, ch2.box[0] + 126, ch2.box[1] - 10, ("1", "2", "3"))
    base = g

    chosen = np.arange(0, int(np.searchsorted(t, 140)) + 1) if stills is None else np.asarray(stills)
    for i in chosen:
        g = Canvas(W, H, base)
        g.text(22, 56, f"{t[i]:.0f} s", 13, SOFT)
        g.text(62, 56, "starts at rest while nadir turns at 152 arcsec per second", 13, SOFT)
        # nadir straight down, body z axis off by the pitch error, drawn `zoom` times larger
        dev = -pitch[i] / 3600 * zoom
        g.line([s, s + [0, 126]], SOFT, 1.5, dash=[6, 5])
        z = unit(-90 + dev) * [1, -1]
        g.arrow(*s, *(s + 122 * z), INK, 2.5, 10)
        if abs(dev) > 1:
            a = np.radians(np.linspace(90, 90 - dev, 24))
            g.line(np.column_stack([s[0] + 92 * np.cos(a), s[1] + 92 * np.sin(a)]), ORANGE, 3)
        side = 1 if dev >= 0 else -1
        g.text(s[0] - side * 10, s[1] + 118, "nadir", 12, SOFT, 1 if side > 0 else 0)
        g.text(s[0] + side * 84, s[1] + 92, f"{abs(pitch[i]):,.0f} arcsec".replace(",", " "), 15, INK, 0 if side > 0 else 1, bold=True)
        g.text(s[0] + side * 84, s[1] + 109, "drawn 60 times larger", 11, SOFT, 0 if side > 0 else 1)
        # along-track is to the left; the array keeps -120 deg to the Sun, which starts overhead
        spacecraft(g, *s, 180 + dev, 90 - 120 - math.degrees(RATE * t[i]), 1.9, wings=1)
        for w in range(3):                                  # the three wheels
            x, y, rad = 84 + 134 * w, 404, 24
            g.circle(x, y, rad, WHEEL[w], 3)
            for q in (0, 120, 240):
                g.line([(x, y), np.array([x, y]) + (rad - 3) * unit(-(angle[i, w] + q)) * [1, -1]], WHEEL[w], 1.6, 0.8)
            g.dot(x, y, 3, WHEEL[w])
            g.text(x + rad + 9, y - 3, f"wheel {w + 1}", 12, SOFT)
            g.text(x + rad + 9, y + 14, f"{speed[i, w]:+,.0f} rpm".replace(",", " "), 13, INK)
        g.line(ch1.points(t[: i + 1], np.maximum(error[: i + 1], 1)), INK, 2)
        g.dot(*ch1.points([t[i]], [max(error[i], 1)])[0], 4, INK, ring=BACK)
        for w in range(3):
            q = ch2.points(t[: i + 1], torque[: i + 1, w])
            g.line(q, WHEEL[w], 2)
            g.dot(*q[-1], 3.5, WHEEL[w], ring=BACK)
        if t[i] >= settled:
            x = float(ch1.x(settled))
            g.dot(x, float(ch1.y(4)), 4, SUN, ring=BACK)
            g.text(x + 2, float(ch1.y(4)) - 26, f"{settled:.0f} s", 13, INK, 0.5, bold=True)
        yield g.frame()


if __name__ == "__main__":
    FIGURES.mkdir(exist_ok=True)
    chosen = sys.argv[1:] or ["wheels", "turn"]
    if "wheels" in chosen:
        write_gif(FIGURES / "wheels.gif", wheels(), (880, 616), hold=3)
    if "turn" in chosen:
        write_gif(FIGURES / "turn.gif", turn(), (880, 480), hold=2.5)
