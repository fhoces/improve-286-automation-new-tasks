"""Second check, by an agent that did not write the translation. Three parts, none of which uses the R code or the first reader
of the figure.   python3 -I second_check.py <package folder> <article.pdf> <working paper.pdf> <out folder>

1. The decomposition written again from the Stata files with pandas, compared with the series of run_all.R.
2. Figure 5 of the working paper (NBER 25684, page 30), read off its own vector graphics.
3. The middle panel of the article's Figure 5 (page 20), read off a picture of the page (pixels, not drawing commands).
Needs pandas 2.2.3, numpy 1.26.4, PyMuPDF 1.27.2."""
import os, sys
import fitz
import numpy as np
import pandas as pd

PKG, ARTICLE, PAPER, OUT = sys.argv[1:5]
NAMES = dict(wbill="cum_delta_wbill_us", prod="cum_prod_effect_wbill", comp="cum_composition", sub="cum_substitution_i",
             tc="cum_task_content_i", neg="cum_task_negative_5yr", pos="cum_task_positive_5yr")
rows = []


def say(part, panel, series, points, ending, ours, largest):
    rows.append([part, panel, series, points, f"{ending:.2f}", f"{ours:.2f}", f"{largest:.1e}" if largest < 1e-6 else f"{largest:.3f}"])


def again(manufacturing, sigma=0.8, growth=0.0146):
    d = pd.read_stata(os.path.join(PKG, "clean_data/panel_beaNAICS.dta"), convert_categoricals=False)
    if manufacturing:
        d = d[d.manufacturing == 1]
    d = d.sort_values(["indcode", "year"]).reset_index(drop=True)
    va, wb, r, w = (d[k].astype(float) for k in ("bea_vadded", "bea_comp", "bls_R_full", "bls_W_adj"))
    total = lambda x: x.groupby(d.year).transform("sum")
    first = lambda x: x.groupby(d.indcode).transform(lambda z: z.iloc[0])
    change = lambda x: x.groupby(d.indcode).diff()
    log = lambda x: np.log(x.where(x > 0))
    lw, lg = log(total(wb) * d.price_us / d.population_us), log(total(va) * d.price_us / d.population_us)
    chi, sl = va / total(va), wb / va
    o = pd.DataFrame(dict(year=d.year, wbill=100 * (lw - first(lw)), prod=100 * (lg - first(lg)),
                          comp=100 * (log(total(chi * sl)) - log(total(first(chi) * sl))))).groupby("year").mean()
    sub = (1 - sigma) * (1 - first(sl)) * (change(log(w)) - change(log(r)) - growth)
    tc = change(log(sl)) - sub
    mean = tc.groupby(d.indcode).transform(lambda z: z.rolling(5, center=True, min_periods=1).mean()).fillna(0)
    for n, x in dict(sub=sub, tc=tc, neg=mean.clip(upper=0), pos=mean.clip(lower=0)).items():
        o[n] = 100 * (x * first(wb / total(wb))).groupby(d.year).sum().cumsum()
        o.loc[1987, n] = 0
    return o


files = ["fig5_economy.csv", "fig5_manufacturing.csv"]
ours = [pd.read_csv(os.path.join(OUT, f)).set_index("year") for f in files]
for k in (0, 1):
    a = again(k == 1)
    for n, full in NAMES.items():
        say("recomputed with pandas", ["economy", "manufacturing"][k], full, 30, a[n].iloc[-1], ours[k][full].iloc[-1], np.abs(a[n] - ours[k][full]).max())

# 2. working paper: markers by colour and shape; the axis from the first and last grid line of each panel
drawn = fitz.open(PAPER)[30].get_drawings()
GRID = (0.92, 0.95, 0.95)
colour = lambda x: tuple(round(v, 2) for v in (x["color"] or x["fill"] or ()))
shape = lambda x: "".join(i[0][0] for i in x["items"])
lines = sorted(x["rect"].y0 for x in drawn if colour(x) == GRID and x["type"] == "s" and shape(x) == "l")
ticks = [list(range(40, -11, -10)), list(range(10, -21, -5)), list(range(10, -31, -10))]
if len(lines) != sum(map(len, ticks)):
    sys.exit("grid lines of the working paper's figure do not match its axis labels")
MARK = dict(wbill=((.5, .5, .5), "lll", 2 / 3), prod=((.59, .71, .69), "cccc", .5), comp=((.24, .39, .49), "r", .5),
            tc=((.89, .49, 0.), "llll", .5), neg=((1., .27, 0.), "cccc", .5), pos=((0., 0., 1.), "lll", 2 / 3))
start = 0
for k, t in enumerate(ticks):
    y = lines[start:start + len(t)]; start += len(t)
    b, a = np.polyfit(y, t, 1); step = y[1] - y[0]
    for n in (["wbill", "prod", "comp", "tc"] if k == 0 else ["pos", "neg", "tc"]):
        c, s, part = MARK[n]
        m = sorted((r.x0, r.y0 + part * (r.y1 - r.y0)) for x in drawn if x["type"] == "s" and colour(x) == c and shape(x) == s
                   for r in [x["rect"]] if y[0] - 1.5 * step < r.y0 < y[-1] + 1.5 * step)
        if len(m) != 30:
            sys.exit(f"working paper, panel {k + 1}, {n}: {len(m)} markers")
        v = a + b * np.array([q[1] for q in m]); o = ours[1 if k == 2 else 0][NAMES[n]].values
        say("working paper, vector", "ABC"[k], NAMES[n], 30, v[-1], o[-1], np.abs(v - o).max())

# 3. article: a picture of the page at 720 dots per inch
z = 10
x = fitz.open(ARTICLE)[17].get_pixmap(matrix=fitz.Matrix(z, z))
pix = np.frombuffer(x.samples, np.uint8).reshape(x.h, x.w, x.n)[2500:3800, 2300:3900, :3].astype(int)
red, green, blue = pix[..., 0], pix[..., 1], pix[..., 2]


def runs(m):
    i = np.where(m)[0]
    return [(s[0], s[-1]) for s in np.split(i, np.where(np.diff(i) > 1)[0] + 1) if len(s)]


grey = (abs(red - 199) < 12) & (abs(green - 201) < 12) & (abs(blue - 202) < 12)
grid = [(p + q) / 2 for p, q in runs(grey[:, 1200:1235].mean(1) > .8)][:6]           # 10, 5, 0, -5, -10, -15
b, a = np.polyfit(grid, [10, 5, 0, -5, -10, -15], 1)
tick = [(p + q) / 2 for p, q in runs((pix[1252:1262].sum(2) < 200).mean(0) > .8)]      # 2007, 2012, 2017
masks = dict(tc=(abs(red - 225) < 25) & (abs(green - 127) < 25) & (blue < 80), neg=(red > 220) & (green < 100) & (blue < 70))
for n, mask in masks.items():
    for year in (2010, 2016):
        c = int(round(tick[0] + (tick[-1] - tick[0]) * (year - 2007) / 10))
        q = runs(mask[:, c - 1:c + 2].any(1)); v = a + b * (q[0][0] + q[-1][1]) / 2; o = ours[0].loc[year, NAMES[n]]
        say("article, pixels", f"B, {year}", NAMES[n], 1, v, o, abs(v - o))

head = ["part", "panel", "series", "points", "read_or_recomputed_last", "run_all_last", "largest_difference"]
with open(os.path.join(OUT, "second_check.tsv"), "w") as f:
    f.write("\n".join("\t".join(map(str, r)) for r in [head] + rows) + "\n")
print("\n".join("\t".join(map(str, r)) for r in [head] + rows))
