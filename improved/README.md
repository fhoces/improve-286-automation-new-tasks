# Automation and New Tasks: the decomposition of labor demand, in R

An improvement of the reproducibility of Acemoglu and Restrepo, "Automation and New Tasks: How Technology Displaces and
Reinstates Labor", Journal of Economic Perspectives 33(2), 2019. The authors' code is in Stata. This is a translation to R of the
part behind Figure 5 (and Figure 3), not the authors' code. See [../IMPROVEMENT-REPORT.md](../IMPROVEMENT-REPORT.md).

**Result.** Every point of the published Figures 3 and 5 comes out, from the authors' processed panels, and for Figure 5 also from the
BEA and BLS workbooks in their package. Some numbers of the text do not. The main one: the text says changes in task content reduced
labor demand by 10 percent, and the run gives 8.9. The authors' own plotted line ends at -8.92. By the project lead's ruling of 22 December 2026
the headline number the paper states decides, so this is a miss.

## Run

Download the authors' package (see [../README.md](../README.md)) and unzip it. From this folder:

    Rscript run_all.R <package folder> out
    Rscript variants.R <package folder> out
    Rscript weights_diagnosis.R <package folder> out
    python3 -I read_published_figures.py <article.pdf> out
    python3 -I second_check.py <package folder> <article.pdf> <working paper.pdf> out

The package folder is the one that holds `dofiles/`, `clean_data/` and `raw_data/`. It is only read. The first command takes
about one second. It ends with "1 checks failed": the four effects miss the observed wage bill by up to 3.0 points, as they do in the
published figure. `read_published_figures.py` needs the article PDF (see the top README for the address).
