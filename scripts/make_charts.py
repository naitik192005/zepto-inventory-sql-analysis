"""Draw the README charts from the CSV files in results/."""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
BLUE, INK, MUTED = "#257de0", "#191919", "#666666"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 10,
                     "text.color": INK, "ytick.color": INK})


def bars(result, label, value, title, subtitle, filename, fmt, note=None):
    data = pd.read_csv(ROOT / "results" / f"{result}.csv")
    names = [str(n).replace(" = ", " =\n") for n in data[label]]
    lines = sum(n.count("\n") + 1 for n in names)
    height = 1.3 + 0.28 * lines + 0.2 * len(names)
    fig, ax = plt.subplots(figsize=(8, height), layout="constrained")
    rows = ax.barh(names, data[value], height=0.55, color=BLUE)
    texts = [fmt(v) for v in data[value]]
    if note:
        texts = [f"{t}  {note(r)}" for t, (_, r) in zip(texts, data.iterrows())]
    ax.bar_label(rows, texts, padding=5, color=INK)
    ax.invert_yaxis()
    ax.margins(x=0.24)
    ax.set_xlim(left=0)
    ax.xaxis.set_visible(False)
    ax.spines[:].set_visible(False)
    ax.tick_params(length=0)
    fig.suptitle(title, x=0.01, ha="left", fontsize=13, fontweight="bold")
    ax.set_title(subtitle, loc="left", fontsize=9.5, color=MUTED)
    fig.savefig(ROOT / "charts" / filename, dpi=160, facecolor="white")
    plt.close(fig)


def of_products(row):
    return f"({row.out_of_stock} of {row.products})"


bars("double_counting", "counted_by", "stock_value",
     "Counting listings more than doubles the stock value",
     "Selling price × available quantity, Rs lakh",
     "double_counting.png", lambda v: f"{v / 1e5:.1f}")
bars("stockout_by_price", "mrp_band_rs", "stockout_pct",
     "Cheaper products are out of stock more often",
     "Share of products out of stock, by MRP in rupees",
     "stockout_by_price.png", lambda v: f"{v:.1f}%", of_products)
bars("stockout_by_group", "category_group", "stockout_pct",
     "Biscuits are out of stock most often",
     "Share of products out of stock. Categories joined by = hold identical products",
     "stockout_by_category.png", lambda v: f"{v:.1f}%", of_products)
