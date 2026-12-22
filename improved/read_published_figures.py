"""Reads the plotted points of Figures 5 and 3 off the published article (a PDF with vector graphics) and compares them
with the series of run_all.R.   python3 -I read_published_figures.py <article.pdf> <out folder>

Vertical scale: the grey grid lines, whose values are printed on the axis. Years: the markers, one per year.
Markers are read at their centre; the substitution effect has no markers and is read off its dashed line.
Needs PyMuPDF. The article is at https://economics.mit.edu (the authors' page) and https://doi.org/10.1257/jep.33.2.3."""
import csv, os, sys
import fitz

BLUE, RED, ORANGE = (0.22, 0.32, 0.64), (0.94, 0.29, 0.14), (0.89, 0.50, 0.15)
PROD, COMP, SUBS, WAGE, GRID = (0.59, 0.72, 0.69), (0.24, 0.39, 0.49), (0.58, 0.55, 0.77), (0.50, 0.50, 0.51), (0.78, 0.79, 0.79)
FIGURES = {
    "Figure 5": dict(page=17, years=range(1987, 2017), ticks=[range(40, -11, -10), range(10, -21, -5), range(10, -31, -10)], files=("fig5_economy.csv", "fig5_manufacturing.csv")),
    "Figure 3": dict(page=15, years=range(1947, 1988), ticks=[range(100, -1, -20), range(20, -21, -10), range(20, -21, -10)], files=("fig3_economy.csv", "fig3_manufacturing.csv")),
}
TASK = [("cum_task_positive_5yr", BLUE), ("cum_task_negative_5yr", RED), ("cum_task_content_i", ORANGE)]
TOP = [("cum_delta_wbill_us", WAGE), ("cum_prod_effect_wbill", PROD), ("cum_composition", COMP), ("cum_substitution_i", SUBS), ("cum_task_content_i", ORANGE)]


def fit(xs, ys):
    n = len(xs); mx, my = sum(xs) / n, sum(ys) / n
    b = sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / sum((x - mx) ** 2 for x in xs)
    return my - b * mx, b


def read(pdf, spec):
    shapes = []
    for d in fitz.open(pdf)[spec["page"]].get_drawings():
        c = d["color"] or d["fill"]
        shapes.append((tuple(round(v, 2) for v in c), d["type"], d["items"], d["rect"]))
    grid = sorted({round(i[1].y, 2) for c, t, it, r in shapes if c == GRID for i in it if i[0] == "l"})
    if len(grid) != sum(len(t) for t in spec["ticks"]):
        sys.exit("grid lines do not match the axis labels")
    years = list(spec["years"]); points = {}
    start = 0
    for k, ticks in enumerate(spec["ticks"]):
        rows = grid[start:start + len(ticks)]; start += len(ticks)
        a, b = fit(rows, list(ticks))
        off = max(abs(a + b * y - v) for y, v in zip(rows, ticks))
        half = (rows[-1] - rows[0]) / (len(rows) - 1)
        inside = lambda y: rows[0] - 1.5 * half < y < rows[-1] + 1.5 * half
        here = [s for s in shapes if inside((s[3].y0 + s[3].y1) / 2)]
        x_of = None
        for name, colour in (TOP if k == 0 else TASK):
            mine = [s for s in here if s[0] == colour]
            if name == "cum_substitution_i":
                ends = sorted({(round(p.x, 3), p.y) for s in mine for i in s[2] if i[0] == "l" for p in i[1:]})
                values = []
                for x in x_of:
                    left = [e for e in ends if e[0] <= x + 0.02]; right = [e for e in ends if e[0] >= x - 0.02]
                    if not left or not right:
                        values.append(None if abs((left or right)[-1 if left else 0][0] - x) > 1 else (left or right)[-1 if left else 0][1]); continue
                    (x0, y0), (x1, y1) = left[-1], right[0]
                    values.append(y0 if x1 - x0 < 1e-6 else y0 + (y1 - y0) * (x - x0) / (x1 - x0))
            else:
                if colour in (BLUE, RED, PROD, COMP):
                    marks = [s for s in mine if s[1] == "f"]
                elif colour == WAGE:
                    marks = [s for s in mine if len(s[2]) == 3]
                else:
                    marks = [s for s in mine if s[2][0][0] in ("qu", "re")]
                # a triangle's centre is two thirds of the way down from its tip
                third = colour in (BLUE, WAGE)
                mid = sorted(((s[3].x0 + s[3].x1) / 2, s[3].y0 + (s[3].y1 - s[3].y0) * (2 / 3 if third else 1 / 2)) for s in marks)
                if len(mid) != len(years):
                    sys.exit(f"panel {k + 1}, {name}: {len(mid)} markers for {len(years)} years")
                x_of = [m[0] for m in mid]
                step = (x_of[-1] - x_of[0]) / (len(years) - 1)
                if max(abs(x - x_of[0] - j * step) for j, x in enumerate(x_of)) > 0.1:
                    sys.exit("markers are not evenly spaced")
                values = [m[1] for m in mid]
            points[k, name] = [None if v is None else a + b * v for v in values]
        points[k, "axis"] = off
    return years, points


def main():
    if len(sys.argv) != 3 or not os.path.isfile(sys.argv[1]):
        sys.exit("usage: python3 -I read_published_figures.py <article.pdf> <out folder>\n"
                 "needs the published article (Journal of Economic Perspectives 33(2), pp. 3-30, https://doi.org/10.1257/jep.33.2.3) as a PDF file")
    pdf, out = sys.argv[1:3]
    summary, rows = [], []
    for fig, spec in FIGURES.items():
        years, pts = read(pdf, spec)
        ours = [{int(float(r["year"])): r for r in csv.DictReader(open(os.path.join(out, f)))} for f in spec["files"]]
        for k, panel in enumerate("ABC"):
            for name, _ in (TOP if k == 0 else TASK):
                src = ours[1 if k == 2 else 0]; gaps = []
                for y, v in zip(years, pts[k, name]):
                    o = float(src[y][name])
                    rows.append([fig, panel, name, y, "" if v is None else f"{v:.3f}", f"{o:.3f}", "" if v is None else f"{o - v:.3f}"])
                    if v is not None:
                        gaps.append((abs(o - v), y))
                g = max(gaps)
                summary.append([fig, panel, name, len(gaps), f"{pts[k, name][-1]:.2f}", f"{float(src[years[-1]][name]):.2f}", f"{sum(x for x, _ in gaps) / len(gaps):.3f}", f"{g[0]:.3f}", g[1]])
    with open(os.path.join(out, "published_figure_points.tsv"), "w") as f:
        f.write("\n".join("\t".join(map(str, r)) for r in [["figure", "panel", "series", "year", "published", "ours", "difference"]] + rows) + "\n")
    head = ["figure", "panel", "series", "points", "published_last_year", "ours_last_year", "mean_abs_difference", "largest_difference", "in_year"]
    with open(os.path.join(out, "published_figure_check.tsv"), "w") as f:
        f.write("\n".join("\t".join(map(str, r)) for r in [head] + summary) + "\n")
    for r in [head] + summary:
        print("  ".join(str(x).ljust(22 if i == 2 else 9) for i, x in enumerate(r)))


main()
