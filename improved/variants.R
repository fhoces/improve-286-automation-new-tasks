# The three other readings named before the work, each run once. They are not results: the baseline reading
# is the one that gives the published figure (published_figure_check.tsv).
# Rscript variants.R <folder of the authors' package> <output folder>
a <- commandArgs(trailingOnly = TRUE); pkg <- a[1]; out <- a[2]
here <- dirname(sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])); source(file.path(here, "decompose.R"))
d <- as.data.frame(haven::read_dta(file.path(pkg, "clean_data/panel_beaNAICS.dta")))
p <- data.frame(id = as.numeric(d$indcode), year = as.numeric(d$year), vadded = d$bea_vadded, comp = d$bea_comp, priceR = d$bls_R_full, priceW = d$bls_W_adj, price_us = d$price_us, population_us = d$population_us)
runs <- list("baseline" = list(), "moving mean only where five years exist" = list(end_mean = "full"), "1987 term left out of the running sum" = list(first_term = FALSE),
             "negative capital price: labor share change kept, no substitution effect" = list(bad_price = "no_substitution"))
res <- do.call(rbind, lapply(names(runs), function(n) {
  s <- do.call(decompose, c(list(p, 1987, 0.0146), runs[[n]]))$series; g <- identity_gap(s); e <- s[nrow(s), ]
  data.frame(variant = n, task_content = e$cum_task_content_i, displacement = e$cum_task_negative_5yr, reinstatement = e$cum_task_positive_5yr, substitution = e$cum_substitution_i,
             largest_identity_gap = g[which.max(abs(g))], gap_2007 = g[s$year == 2007], gap_2008 = g[s$year == 2008], gap_2016 = g[s$year == 2016])
}))
res[-1] <- round(res[-1], 3); write.table(res, file.path(out, "variants.tsv"), sep = "\t", row.names = FALSE, quote = FALSE); print(res, row.names = FALSE)
