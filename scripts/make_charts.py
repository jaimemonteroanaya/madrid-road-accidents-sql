"""Draw the README charts from accidents_2024.db (run build_database.py first)."""
import sqlite3
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "images"
BLUE, ORANGE, TEXT, MUTED, GRID = "#257de0", "#f47230", "#191919", "#666666", "#e6e6e6"

plt.rcParams.update({
    "svg.fonttype": "none", "font.family": "sans-serif",
    "font.sans-serif": ["Arial", "Helvetica", "DejaVu Sans"], "font.size": 10,
    "text.color": TEXT, "axes.labelcolor": MUTED, "xtick.color": MUTED, "ytick.color": MUTED,
    "axes.edgecolor": GRID, "axes.spines.top": False, "axes.spines.right": False,
    "figure.facecolor": "white", "axes.facecolor": "white", "svg.hashsalt": "accidents",
})

con = sqlite3.connect(ROOT / "accidents_2024.db")
q = lambda sql: con.execute(sql).fetchall()
MADRID = "municipality_code = 28079"


def finish(fig, ax, name, title, subtitle):
    ax.set_title(title, loc="left", fontsize=12, fontweight="bold", pad=22)
    ax.text(0, 1.02, subtitle, transform=ax.transAxes, fontsize=9, color=MUTED)
    fig.text(0.01, 0.01, "Source: DGT, road accidents with victims 2024", fontsize=8, color=MUTED)
    fig.tight_layout(rect=(0, 0.03, 1, 1))
    fig.savefig(OUT / name, metadata={"Date": None})
    plt.close(fig)


# 1. Accidents by hour, Madrid city
rows = q(f"SELECT hour, COUNT(*) FROM accidents WHERE {MADRID} GROUP BY hour ORDER BY hour")
fig, ax = plt.subplots(figsize=(8, 3.6))
ax.bar([h for h, _ in rows], [n for _, n in rows], color=BLUE, width=0.75)
ax.set_xticks(range(0, 24, 2), [f"{h}h" for h in range(0, 24, 2)])
ax.yaxis.grid(True, color=GRID); ax.set_axisbelow(True); ax.tick_params(length=0)
ax.set_ylabel("Accidents")
finish(fig, ax, "accidents_by_hour.svg", "Accidents peak at lunchtime and the evening rush",
       "Accidents with victims by hour of the day, Madrid city, 2024")

# 2. Serious victims per 1,000 accidents by accident type, Madrid city
rows = q(f"""SELECT t.description, 1000.0*SUM(killed+seriously_injured)/COUNT(*)
             FROM accidents a JOIN accident_types t USING (accident_type)
             WHERE {MADRID} GROUP BY t.description HAVING COUNT(*) >= 100 ORDER BY 2""")
fig, ax = plt.subplots(figsize=(8, 4.4))
labels, vals = zip(*rows)
bars = ax.barh(labels, vals, color=[ORANGE if l == "Pedestrian hit" else BLUE for l in labels], height=0.7)
for b, v in zip(bars, vals):
    ax.text(v + 2, b.get_y() + b.get_height() / 2, f"{v:.0f}", va="center", fontsize=9, color=TEXT)
ax.xaxis.grid(True, color=GRID); ax.set_axisbelow(True); ax.tick_params(length=0)
ax.set_xlabel("Killed + seriously injured per 1,000 accidents")
finish(fig, ax, "severity_by_accident_type.svg", "Pedestrian hits are the most severe accident type",
       "Accident types with at least 100 accidents, Madrid city, 2024")

# 3. Share of serious accidents by time band, Madrid city
rows = q(f"""SELECT CASE WHEN hour BETWEEN 0 AND 6 THEN 'Early morning\n0-6h'
                         WHEN hour BETWEEN 7 AND 14 THEN 'Morning\n7-14h'
                         WHEN hour BETWEEN 15 AND 20 THEN 'Afternoon\n15-20h'
                         ELSE 'Night\n21-23h' END AS band,
                    MIN(hour), COUNT(*), 100.0*AVG(killed+seriously_injured > 0)
             FROM accidents WHERE {MADRID} GROUP BY band ORDER BY 2""")
fig, ax = plt.subplots(figsize=(6.5, 3.6))
labels = [f"{b}\n({n:,} accidents)" for b, _, n, _ in rows]
vals = [p for *_, p in rows]
bars = ax.bar(labels, vals, color=[ORANGE if i == 0 else BLUE for i in range(len(vals))], width=0.6)
for b, v in zip(bars, vals):
    ax.text(b.get_x() + b.get_width() / 2, v + 0.2, f"{v:.1f}%", ha="center", fontsize=9, color=TEXT)
ax.yaxis.grid(True, color=GRID); ax.set_axisbelow(True); ax.tick_params(length=0)
ax.set_ylim(0, max(vals) * 1.15)
ax.set_ylabel("% of accidents with a killed or\nseriously injured victim")
finish(fig, ax, "severity_by_time_band.svg", "Fewer accidents at night, but more serious ones",
       "Share of accidents with a killed or seriously injured victim, Madrid city, 2024")

# 4. Deaths per 1,000 accidents by province: top 10, Madrid and the Spanish average
rows = q("""SELECT p.province, 1000.0*SUM(killed)/COUNT(*) AS rate
            FROM accidents a JOIN provinces p USING (province_code)
            GROUP BY p.province HAVING COUNT(*) >= 1000 ORDER BY rate DESC""")
spain = q("SELECT 1000.0*SUM(killed)/COUNT(*) FROM accidents")[0][0]
top = rows[:10]
madrid_rank = [r[0] for r in rows].index("Madrid") + 1
show = top + [("Madrid", dict(rows)["Madrid"])]
labels = [p if p != "Madrid" else f"Madrid (#{madrid_rank})" for p, _ in show][::-1]
vals = [v for _, v in show][::-1]
fig, ax = plt.subplots(figsize=(8, 4.6))
bars = ax.barh(labels, vals, color=[ORANGE if l.startswith("Madrid") else BLUE for l in labels], height=0.7)
for b, v in zip(bars, vals):
    ax.text(v + 0.5, b.get_y() + b.get_height() / 2, f"{v:.1f}", va="center", fontsize=9, color=TEXT)
ax.axvline(spain, color=TEXT, linewidth=1, linestyle=(0, (3, 3)))
ax.text(spain + 0.5, 0, f"Spain average: {spain:.1f}", va="center", fontsize=9, color=TEXT)
ax.xaxis.grid(True, color=GRID); ax.set_axisbelow(True); ax.tick_params(length=0)
ax.set_xlabel("Deaths per 1,000 accidents with victims")
finish(fig, ax, "deaths_per_1000_by_province.svg", "Madrid has many accidents but few of them are fatal",
       f"Ten deadliest provinces and Madrid (rank {madrid_rank} of {len(rows)}); provinces with 1,000+ accidents, 2024")
print("charts written", spain, madrid_rank, len(rows), dict(rows)["Madrid"])
