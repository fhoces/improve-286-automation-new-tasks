# A diagnosis, not a result. The authors' code keeps two sets of weights: the 1987 wage bill share, which it uses and labels
# "published version", and last year's share, which it computes and never uses, labelled "working-paper version" (line 197 of
# decomposition 1987-2017.do, line 136 of the manufacturing twin). This runs the second set once, to see whether the
# text's "10 percent" comes from it. It does not.
# Rscript weights_diagnosis.R <folder of the authors' package> <output folder>
a <- commandArgs(trailingOnly = TRUE); pkg <- a[1]; out <- a[2]
here <- dirname(sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])); source(file.path(here, "decompose.R"))
d <- as.data.frame(haven::read_dta(file.path(pkg, "clean_data/panel_beaNAICS.dta")))
p <- data.frame(id = as.numeric(d$indcode), year = as.numeric(d$year), vadded = d$bea_vadded, comp = d$bea_comp, priceR = d$bls_R_full, priceW = d$bls_W_adj, price_us = d$price_us, population_us = d$population_us)
man <- !is.na(d$manufacturing) & d$manufacturing == 1
res <- do.call(rbind, lapply(c("economy", "manufacturing"), function(k) do.call(rbind, lapply(c("base", "lagged"), function(w) {
  s <- decompose(if (k == "economy") p else p[man, ], 1987, 0.0146, weights = w)$series; g <- identity_gap(s); e <- s[nrow(s), ]
  data.frame(sector = k, weights = w, task_content = e$cum_task_content_i, displacement = e$cum_task_negative_5yr, reinstatement = e$cum_task_positive_5yr,
             substitution = e$cum_substitution_i, largest_identity_gap = g[which.max(abs(g))], gap_2016 = g[length(g)])
}))))
res[-(1:2)] <- round(res[-(1:2)], 3); write.table(res, file.path(out, "weights_diagnosis.tsv"), sep = "\t", row.names = FALSE, quote = FALSE); print(res, row.names = FALSE)
