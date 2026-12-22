# Runs everything:  Rscript run_all.R <folder of the authors' package> <output folder>
# The package folder is the one that holds dofiles/, clean_data/ and raw_data/. It is only read.
a <- commandArgs(trailingOnly = TRUE); if (length(a) != 2) stop("usage: Rscript run_all.R <package> <out>")
pkg <- a[1]; out <- a[2]; dir.create(out, showWarnings = FALSE, recursive = TRUE)
here <- dirname(sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1]))
source(file.path(here, "decompose.R")); source(file.path(here, "build_panel.R")); source(file.path(here, "figure.R"))

SIGMA <- 0.8; G_1987 <- 0.0146; G_1947 <- 0.02                       # executer_final.do, lines 24 to 26
log_file <- file.path(out, "checks.txt"); cat("", file = log_file); failed <- 0
say <- function(...) { s <- paste0(...); cat(s, "\n", sep = ""); cat(s, "\n", sep = "", file = log_file, append = TRUE) }
check <- function(ok, what) { ok <- isTRUE(ok); if (!ok) failed <<- failed + 1; say(if (ok) "PASS  " else "FAIL  ", what) }
save_csv <- function(x, f) write.csv(format(x, digits = 12, trim = TRUE), file.path(out, f), row.names = FALSE, quote = FALSE)
plain <- function(d) { d <- as.data.frame(d); d[] <- lapply(d, function(v) { attributes(v) <- NULL; v }); d }
cols <- function(d, id, va, wb, r, w) data.frame(id = d[[id]], year = d$year, vadded = d[[va]], comp = d[[wb]], priceR = d[[r]], priceW = d[[w]],
                                                 price_us = d$price_us, population_us = d$population_us, manufacturing = d$manufacturing)
manuf <- function(p) p[!is.na(p$manufacturing) & p$manufacturing == 1, ]

say("== Tier 1: the authors' processed panel, clean_data/panel_beaNAICS.dta")
d <- plain(haven::read_dta(file.path(pkg, "clean_data/panel_beaNAICS.dta")))
seven <- c("bea_vadded", "bea_comp", "bls_R_full", "bls_W_adj", "price_us", "population_us")
check(nrow(d) == 1830 && length(unique(d$indcode)) == 61 && identical(range(d$year), c(1987, 2016)) && !anyDuplicated(d[c("indcode", "year")]), "1,830 rows, 61 industries, 1987 to 2016, no duplicate")
check(!anyNA(d[seven]), "no missing value in the six columns read")
neg <- d[d$bls_R_full <= 0, ]
check(nrow(neg) == 1 && neg$indcode == 50 && neg$year == 2008, "one capital price is not positive: securities, commodity contracts, and investments, 2008")
check(length(unique(manuf(d)$indcode)) == 19 && nrow(manuf(d)) == 570, "19 manufacturing industries, 570 rows")
p1 <- cols(d, "indcode", "bea_vadded", "bea_comp", "bls_R_full", "bls_W_adj")
econ <- decompose(p1, 1987, G_1987, SIGMA); man <- decompose(manuf(p1), 1987, G_1987, SIGMA)
na <- which(is.na(econ$task_content), arr.ind = TRUE)
check(sum(!is.na(econ$task_content)) == 1767 && all(is.na(econ$task_content[1, ])) &&
      setequal(econ$years[na[na[, 1] > 1, 1]], c(2008, 2009)) && all(econ$ids[na[na[, 1] > 1, 2]] == 50), "change in task content: 1,767 values, missing where Stata would leave it missing")
check(abs(sum(econ$base_share) - 1) < 1e-12 && abs(sum(man$base_share) - 1) < 1e-12, "weights sum to 1")
check(nrow(econ$series) == 30 && nrow(man$series) == 30, "30 years in each result")
check(all(unlist(econ$series[1, -1]) == 0), "every series is 0 in 1987")
gap_line <- function(x, what) { g <- identity_gap(x$series); k <- which.max(abs(g)); say(sprintf("INFO  %s: largest gap between the observed change and the sum of the four effects: %.3f points in %d (last year %.3f)", what, g[k], x$years[k], g[length(g)])); max(abs(g)) }
check(gap_line(econ, "economy, 1987-2016") <= 2, "economy: the four effects add up to the observed change within 2 points in every year")
invisible(gap_line(man, "manufacturing, 1987-2016"))
save_csv(econ$series, "fig5_economy.csv"); save_csv(man$series, "fig5_manufacturing.csv")

say("== Tier 2: the panel made again from the workbooks")
ours <- build_panel(pkg); save_csv(ours, "panel_ours.csv")
m <- merge(ours, d, by = c("industry_bea", "year"), suffixes = c("", ".shipped"))
check(nrow(ours) == 1830 && nrow(m) == 1830, "1,830 rows, all matched to the shipped panel")
cmp <- list()
for (v in c("bea_vadded", "bea_comp", "price_us", "population_us")) {
  r <- abs(m[[v]] / m[[paste0(v, ".shipped")]] - 1)
  cmp[[v]] <- data.frame(column = v, cells = length(r), within = sum(r <= 1e-6), tolerance = 1e-6, largest_relative_difference = max(r), compared = "cell by cell")
}
same <- identical(ifelse(is.na(m$manufacturing), 0, m$manufacturing), ifelse(is.na(m$manufacturing.shipped), 0, m$manufacturing.shipped))
cmp$man <- data.frame(column = "manufacturing", cells = 1830, within = if (same) 1830 else NA, tolerance = 0, largest_relative_difference = if (same) 0 else NA, compared = "cell by cell")
for (v in c("bls_R_full", "bls_W_adj")) {
  ratio <- m[[v]] / m[[paste0(v, ".shipped")]]; r <- abs(ratio / ave(ratio, m$industry_bea, FUN = median) - 1)
  cmp[[v]] <- data.frame(column = v, cells = length(r), within = sum(r <= 1e-5), tolerance = 1e-5, largest_relative_difference = max(r), compared = "ratio to the shipped column, constant within an industry")
}
cmp <- do.call(rbind, cmp); write.table(cmp, file.path(out, "panel_comparison.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
for (k in seq_len(nrow(cmp))) check(cmp$within[k] == cmp$cells[k], sprintf("%s: %s of %d cells agree (%s), largest relative difference %.1e", cmp$column[k], cmp$within[k], cmp$cells[k], cmp$compared[k], cmp$largest_relative_difference[k]))
p2 <- cols(ours, "industry_bea", "bea_vadded", "bea_comp", "bls_R_full", "bls_W_adj")
econ2 <- decompose(p2, 1987, G_1987, SIGMA); man2 <- decompose(manuf(p2), 1987, G_1987, SIGMA)
save_csv(econ2$series, "fig5_economy_from_workbooks.csv"); save_csv(man2$series, "fig5_manufacturing_from_workbooks.csv")
gap <- max(abs(as.matrix(econ2$series) - as.matrix(econ$series)), abs(as.matrix(man2$series) - as.matrix(man$series)))
check(gap < 5e-5, sprintf("every point of the three panels equals tier 1 to four decimals (largest difference %.1e)", gap))

say("== Tier 3: 1947 to 1987, the authors' processed panel, clean_data/panel_bea72.dta")
b <- plain(haven::read_dta(file.path(pkg, "clean_data/panel_bea72.dta")))
p3 <- cols(b, "indcode", "bea72_vadded", "bea72_comp", "bea72_R_full", "bea72_W_unadj")
econ3 <- decompose(p3, 1947, G_1947, SIGMA); man3 <- decompose(manuf(p3), 1947, G_1947, SIGMA)
nor <- unique(b$indcode[is.na(b$bea72_R_full)])
say("INFO  industries with no capital price in some year: ", length(nor), " (their change in task content is missing there, and Stata's sums skip it)")
for (i in nor) say("INFO    ", unique(b$industry_consolidated[b$indcode == i]), ": ", sum(is.na(b$bea72_R_full[b$indcode == i])), " of 41 years, ", sprintf("%.2f%%", 100 * econ3$base_share[econ3$ids == i]), " of the 1947 wage bill")
invisible(gap_line(econ3, "economy, 1947-1987")); invisible(gap_line(man3, "manufacturing, 1947-1987"))
save_csv(econ3$series, "fig3_economy.csv"); save_csv(man3$series, "fig3_manufacturing.csv")

say("== Against the numbers printed in the paper")
pr <- read.delim(file.path(here, "printed_numbers.tsv"), quote = "")
last <- function(x, s) x$series[nrow(x$series), s]
compare <- function(econ, man, source) do.call(rbind, lapply(seq_len(nrow(pr)), function(k) {
  q <- pr[k, ]; old <- q$period == "1947-1987"
  x <- if (old) (if (q$sector == "economy") econ3 else man3) else (if (q$sector == "economy") econ else man)
  v <- last(x, q$series); div <- if (q$kind == "cumulative") NA else if (old) 40 else c(29, 30)
  do.call(rbind, lapply(div, function(h) { val <- if (is.na(h)) v else v / h
    rel <- abs(val / q$printed - 1); rounds <- abs(val - q$printed) <= 0.5 * 10^(-q$digits) + 1e-12
    data.frame(id = q$id, period = q$period, sector = q$sector, series = q$series, role = q$role, kind = q$kind, years = h, start = if (old) "shipped panel" else source,
      cumulative = round(v, 6), ours = round(val, 6), printed = q$printed, difference_pct = round(100 * rel, 2), rounds_to_printed = rounds, pass = rounds || rel <= 0.04) }))
}))
mt <- rbind(compare(econ, man, "shipped panel"), subset(compare(econ2, man2, "workbooks"), period == "1987-2017"))
write.table(mt, file.path(out, "match.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
for (k in seq_len(nrow(mt))) { q <- mt[k, ]; say(if (q$pass) "MATCH " else "MISS  ", q$id, " ", q$period, " ", q$sector, " ", q$series, " (", q$kind, if (!is.na(q$years)) paste0(", ", q$years, " years"), ", from ", q$start, "): ", sprintf("%.3f", q$ours), " against ", q$printed, ", ", q$difference_pct, "% [", q$role, "]") }

draw_figure(econ$series, man$series, 1987, 2017, file.path(out, "figure5.png"))
draw_figure(econ3$series, man3$series, 1947, 1987, file.path(out, "figure3.png"))
say("== ", failed, " checks failed (MATCH and MISS lines are counted apart: ", sum(!mt$pass), " misses)")
