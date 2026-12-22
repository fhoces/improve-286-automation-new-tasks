# Improvement report: automation, new tasks and labor demand

| | |
|---|---|
| Study | Automation and New Tasks: How Technology Displaces and Reinstates Labor |
| Authors | Daron Acemoglu and Pascual Restrepo, 2019 |
| Version used | Journal of Economic Perspectives 33(2), 3-30, https://doi.org/10.1257/jep.33.2.3, and NBER Working Paper 25684 for the appendix |
| Census score before | 4 of 7: licensed software (needs Stata) |
| Census score after | 5 of 7: translation to R of the part behind Figure 5, run on the authors' package; the text's "10 percent" is missed (8.9). Mark "our translation" |
| Date | 22 December 2026 |
| Done by | Claude Opus 5.6 (translation, checks, report), a second Claude Opus 5.6 agent (second check); plan by Claude Fable 5.2, under the census project's improvement protocol |
| Cost | 4.77 dollars at API list prices: 2.21 for the code and its checks and 2.56 for the second check, both of 22 December |

## 1. Summary
The authors published their code and data, but the code runs only in Stata, a licensed program. This repository translates the part
behind the main figure to R and runs it, first on the authors' processed panel and then on a panel made again from the
BEA and BLS workbooks in their package. All points of the published figure come out. Some numbers of the text do not. The main one is
the "10 percent" fall in labor demand from changes in task content: the code gives 8.9, and the authors' own plotted line for it ends at -8.92. All 11 series of the authors' Figure 5 agree with the run. Nothing suggests that the authors made an error: where the 10 percent comes from is not known.

The project lead ruled on 22 December 2026 that, when a paper's text and its own figure disagree, the headline number the paper states decides. The text says 10 percent and the run gives 8.9. That is a miss, so the study moves from 4 to 5 of 7.

## 2. What the authors published
The "Replication Files" of this paper: a package with 24 Stata programs, raw workbooks, processed files and a readme, on the first author's data page at MIT
(https://economics.mit.edu/people/faculty/daron-acemoglu/data-archive, downloaded 22 December 2026). It holds no log and no output, and
no line of the code prints the numbers quoted in the text.

Not looked at: another copy may be openICPSR project 114030, and the journal's own page. Both refuse scripts. Whether the archive
copy equals the package used here is not known.

## 3. What was improved
All of it is in `improved/`.

- **The decomposition in R.** `decompose.R` translates the lines of `decomposition 1987-2017.do` and of its manufacturing twin that lead to
  Figure 5. Each step names its line in the Stata file. The same function gives Figure 3 (1947 to 1987).
- **The panel from the workbooks.** `build_panel.R` translates the parts of the two cleaning programs that make the columns Figure 5 needs.
  It reads three BEA and BLS workbooks, the industry crosswalk and two aggregate series. It takes nothing from the processed files.
- **The numbers behind the figures.** The authors' code only draws. `run_all.R` writes each series to a file and compares the last
  year with the text.
- **The published figure as numbers.** `read_published_figures.py` reads the plotted points off the article's vector graphics.

## 4. How it was checked
The first table was run by the first agent. A second agent ran everything again from a separate copy: all 15 output files
are identical, byte for byte. Its own checks are in the second table.

| Check | Result |
|---|---|
| Published Figure 5, 11 series of 30 points, against the translation | passed: largest difference 0.003 points, 0.02 for the substitution effect (it has no markers) |
| Published Figure 3, 11 series of 41 points | passed: largest difference 0.007 points, 0.06 for the substitution effect |
| Our panel against the authors' processed panel, 1,830 rows | passed: value added, compensation, price index, population and the manufacturing flag are equal in every cell. The two BLS prices are equal up to a base year, to 1 part in 10 million |
| Figure 5 from our panel against Figure 5 from theirs | passed: equal to 6 decimals |
| **Change in task content, 1987 to 2016: 10 percent in the text (the number that decides)** | **failed: 8.9** |
| Reinstatement, 0.35 percent a year in the text | failed: 0.40 over 29 years, 0.39 over 30 |
| Wage bill 1.33, productivity 1.54, displacement 0.7 percent a year | passed, over 29 and over 30 years |
| The four effects add up to the observed wage bill within 2 points | failed: up to 3.0 points (2008), 1.6 in 2016. The published figure has the same gap |

| Second check (`improved/second_check.py`, `out/second_check.tsv`) | Result |
|---|---|
| Stata lines behind the figure read again one by one against the R code: weights, yearly changes, moving mean, base year, both runs | passed: no error found |
| Decomposition written again in Python from the Stata files, whole economy and manufacturing | passed: equal to 11 decimals |
| The article's task content line in 2016, read from a picture of the page instead of the drawing commands | passed: -8.91 (-9.96 in 2010, its lowest point) |
| Figure 5 of the NBER working paper of March 2019, 10 series of 30 points | passed: largest difference 0.003 points. Its task content line also ends at -8.92 |
| Unused "working-paper version" weights, run once as a diagnosis | they do not explain the 10: they give 5.9 |

Also reported, not deciding (all in `out/match.tsv`):

- Task content per year is 0.31 over 29 years (0.30 over 30), against 0.35 in the text.
- Manufacturing displacement is 33.9 percent. The main text prints "about 30", the appendix 33.
- For 1947 to 1987, wage bill, productivity and displacement match. Reinstatement is 0.450 against 0.47, a miss by 4.2 percent.

**On the miss.** The sentence is on page 20 of the article: changes in task content "reduced labor demand by 10 percent during this
period". It speaks of the whole economy, of the net change in task content, and of 1987 to 2017. The published figure rules out a
translation error: its line for the same quantity ends at -8.9 in 2016, as ours does. Readings tried:

| Reading of the 10 percent | Fits? |
|---|---|
| Rounded from 8.9 | Only to the nearest ten. To a whole number it is 9 |
| A percent change instead of 100 times a change in logs | No: 8.5 percent, further away |
| The lowest point, 2010 | The size fits (9.95), the sentence does not: it speaks of the whole period |
| Manufacturing | No: 20.6 |
| Displacement alone, whole economy | No: 20.7 |
| The text's own yearly rate, 0.35, times 29 years | Yes: 10.2. But the figure gives 0.31 a year, not 0.35 |

So the text's 10 agrees with the text's 0.35 and not with the figure. The working paper of March 2019 has the same sentence and the same figure.
Where the 0.35 and the 10 come from is not known. Three other readings of the Stata code were run once each. None gives 10
(`out/variants.tsv`).

**On the unused weights.** The code computes a second set of weights and never uses it: each industry's share of the wage bill in the
year before, instead of its share in 1987. The authors label it "working-paper version". With it the change in task content is -5.9
for the whole economy and -19.1 for manufacturing (`out/weights_diagnosis.tsv`). It moves away from 10. The working paper's own Figure 5 uses the
1987 weights too. This run is a diagnosis and enters no result.

**On the gap in the sum.** Two things explain all of it. The weights are fixed in 1987 and the changes are in logs, which the appendix
calls an approximation (page A-8): up to 2.2 points, 1.8 in 2016. And the BLS price of capital for securities and commodity contracts is negative
in 2008, so its log is missing and the industry drops out of the sums for 2008 and 2009: 0.8 points in 2008, -0.2 from 2009 on.

## 5. What it does not do
- It does not cover Table 1 (what explains the changes across industries), the appendix figures, or other values of the elasticity.
- It does not start Figure 3 from raw data. Only the processed panel is used there. Two of its 43 industries have no price of capital
  (1.8 percent of the 1947 wage bill), so their change in task content is missing, as in the authors' run.
- It does not download the BEA and BLS data again. It uses the workbooks the authors shipped.
- It does not test the method. The change in task content is a residual, and it depends on an imposed elasticity (0.8) and growth rate
  (1.46 percent a year).

## 6. Choices the paper does not state
Full list in `improved/out/choices.tsv`.

- **What decides the match.** The main output is a figure that prints no numbers, and the text and the figure disagree. The project lead
  ruled on 22 December 2026 that, when a paper's text and its own figure disagree, the headline number the paper states decides. This is settled.
  The text says 10 percent and the run gives 8.9: a miss, so 5 of 7. The authors' own plotted line ends at -8.92 and agrees with the run.

| What could decide | Compared how | Match | Level |
|---|---|---|---|
| The text's 10 percent (the ruling) | 8.9 against 10 | no | 5 |
| The text's 10 percent | as levels, 0.915 against 0.90, the general rule of the census scale | yes, 1.6 percent apart | 7 |
| The published figure | point by point | yes | 7 |

The comparison in levels is a weak test here. It would also accept 9.1, a variant that misses the published figure
(`improved/out/variants.tsv`), and in that case the improvement rules ask for a match to the printed digits, which 8.9 fails.

The workbooks in the package count as raw data: the project lead ruled so for this study on 20 November 2026, on the condition
that the authors' cleaning code is translated and run on them, which is done here. Population and the price index are small files
the authors made from public series, and are used as shipped.

The data end in 2016 while the paper writes 2017. Rates per year are given over 29 and 30 years. The text itself seems to use both: its
1.33 for the wage bill is the figure's value over 30 years, its 1.54 for productivity is the figure's value over 29.

## 7. How to get the data
Everything is in the authors' package, the "Replication Files" on the page in section 2. The article is the journal's
(https://doi.org/10.1257/jep.33.2.3) and the working paper is NBER 25684 (https://www.nber.org/papers/w25684). This repository holds no
input data, no script of the authors, and no table that repeats their panel row by row. The code writes the panel made from the workbooks
(`out/panel_ours.csv`) and the plotted points read off the article (`out/published_figure_points.tsv`). Both are left out here and ignored by git.
The size of the gaps between the plotted points and the run is kept (`improved/out/published_figure_check.tsv`).

## 8. How to run it
R 4.4.0 with haven 2.5.4 and readxl 1.4.3; Python 3.11 with PyMuPDF 1.27.2, pandas 2.2.3 and numpy 1.26.4 for the checks. A few seconds.
The two PDFs are the article and the NBER working paper, to download from the addresses in section 7.

From the folder `improved/`:

    Rscript run_all.R <package folder> out
    Rscript variants.R <package folder> out
    Rscript weights_diagnosis.R <package folder> out
    python3 -I read_published_figures.py <article.pdf> out
    python3 -I second_check.py <package folder> <article.pdf> <working paper.pdf> out

The package folder is the one that holds `dofiles/`, `clean_data/` and `raw_data/`. It is only read. The first command ends with
"1 checks failed", the sum of the four effects in section 4.

## 9. Files
- `README.md`: what this repository is, where to get the originals, how to run.
- `improved/`: the R and Python code, `printed_numbers.tsv` (the numbers the paper prints, with their pages), `requirements.txt`.
- `improved/out/`: the series (`fig5_*.csv`, `fig3_*.csv`), the figures, the checks, the match with the printed numbers, the variants,
  the weights diagnosis, the second check, the gaps to the published figure, the list of choices, and the checksums of the package files before the run.
