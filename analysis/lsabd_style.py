"""House style for Python figures (the same colours and look as R/style.R).

Usage in a notebook in analysis/ (see style guide, section 9):

    import lsabd_style as st
    st.apply()                       # font, colours, grid
    ...
    st.save(fig, "fig_05_roc")       # results/figures/fig_05_roc.png + .pdf
"""
from pathlib import Path

import matplotlib as mpl
import matplotlib.pyplot as plt
from matplotlib import font_manager
from cycler import cycler

# Colours (identical to lsabd in R/style.R)
TEAL, AMBER = "#0F7C80", "#D8901A"
TEXT, MUTED, GRID = "#22313F", "#5E6B78", "#E3EAEA"
NA = "#C9D1D6"  # not significant / context
CAT = ["#0F7C80", "#D8901A", "#0A5155", "#8B5A2B", "#86C2C3", "#E2C18C"]

FIGURES = Path(__file__).resolve().parent.parent / "results" / "figures"


def cat(n):
    """The first n colours for unordered groups (max 6)."""
    return CAT[:n]


def apply():
    """Set the house style for all following matplotlib figures."""
    installed = {f.name for f in font_manager.fontManager.ttflist}
    font = "IBM Plex Sans" if "IBM Plex Sans" in installed else "DejaVu Sans"
    if font != "IBM Plex Sans":
        print("IBM Plex Sans is not installed: figures use the default font (see the style guide).")
    mpl.rcParams.update({
        "font.family": font,
        "font.size": 10,
        "text.color": TEXT,
        "axes.labelcolor": MUTED,
        "axes.titlesize": 12,
        "axes.titleweight": "bold",
        "axes.titlelocation": "left",
        "axes.edgecolor": MUTED,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.spines.left": False,
        "axes.grid": True,
        "axes.grid.axis": "y",  # horizontal grid lines only
        "grid.color": GRID,
        "axes.prop_cycle": cycler(color=CAT),
        "xtick.color": MUTED,
        "ytick.color": MUTED,
        "ytick.left": False,
        "legend.frameon": False,
        "figure.facecolor": "white",
        "savefig.facecolor": "white",
        "scatter.marker": "o",
        "lines.markersize": 3,
    })


def save(fig, name, width=6.3, height=None):
    """Save fig as results/figures/<name>.png (300 dpi) and .pdf."""
    FIGURES.mkdir(parents=True, exist_ok=True)
    if height is not None:
        fig.set_size_inches(width, height)
    fig.savefig(FIGURES / f"{name}.png", dpi=300, bbox_inches="tight")
    fig.savefig(FIGURES / f"{name}.pdf", bbox_inches="tight")
