# Improvement of "Automation and New Tasks: How Technology Displaces and Reinstates Labor" (Acemoglu and Restrepo)

Journal of Economic Perspectives 33(2), 2019, pp. 3-30, https://doi.org/10.1257/jep.33.2.3 (also NBER Working Paper 25684).

**What was improved, and how it was checked: see the report, [IMPROVEMENT-REPORT.md](IMPROVEMENT-REPORT.md).**

This repository holds one improvement made by the census of quantitative analyses of AI and the US economy. The authors published their code
in Stata, a licensed program. The census project translated to R the part behind Figures 5 and 3 and ran it on the authors' own files.
Every point of the published Figure 5 comes out. The text's headline number does not: the text says changes in task content reduced labor
demand by 10 percent, and the run gives 8.9. The authors' own plotted line ends at -8.92, so the figure and the run agree. Mark: "our translation".
Everything is in `improved/`. The repository holds none of the authors' materials and no input data.

## Where to get the original materials

- **The authors' package**: the "Replication Files" of this paper, on Daron Acemoglu's data archive page at MIT:
  https://economics.mit.edu/people/faculty/daron-acemoglu/data-archive. Unzip it. The folder to use holds `dofiles/`, `clean_data/` and `raw_data/`.
  Another copy may be openICPSR project 114030 (not looked at).
- **The article**: https://doi.org/10.1257/jep.33.2.3. It is needed only for the two checks that read the published figures.
- **The working paper** (NBER 25684, March 2019, with the appendix): https://www.nber.org/papers/w25684. Needed only for `second_check.py`.
- No other input. The BEA and BLS workbooks, the industry crosswalk and the population and price series are all inside the package.

## Running

R 4.4.0 with haven and readxl; Python 3.11 with PyMuPDF, pandas and numpy for the checks (`improved/requirements.txt`).
From the folder `improved/`, with `<package folder>` the unzipped package:

    Rscript run_all.R <package folder> out                 # about one second
    Rscript variants.R <package folder> out
    Rscript weights_diagnosis.R <package folder> out
    python3 -I read_published_figures.py <article.pdf> out
    python3 -I second_check.py <package folder> <article.pdf> <working paper.pdf> out

The package is only read. The first command ends with "1 checks failed": the four effects miss the observed wage bill by up to 3.0 points,
as they do in the published figure. The output folder `out/` holds the numbers that this repository keeps.
