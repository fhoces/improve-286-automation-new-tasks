# The decomposition of labor demand of Acemoglu and Restrepo (2019), translated from Stata to R.
#
# Source, in the authors' package:
#   D87 = dofiles/decomposition 1987-2017.do                  (Figure 5, top and middle panels)
#   M87 = dofiles/decomposition 1987-2017, manufacturing.do   (Figure 5, bottom panel)
# The two scripts take the same steps. M87 first keeps the manufacturing industries, so its totals and weights are
# taken within manufacturing. The scripts for 1947-1987 differ only in the input file, the four column names and the
# growth rate. Line numbers below are of D87, then of M87.
#
# Missing values follow Stata: a log of a number that is not positive is missing; total(), collapse (sum) and
# rangestat (mean) skip missing values; min(x, 0) and max(x, 0) with x missing give 0.

ln <- function(x) { x <- as.numeric(x); out <- rep(NA_real_, length(x)); ok <- !is.na(x) & x > 0; out[ok] <- log(x[ok]); out }

# panel: data frame with id, year, vadded, comp, priceR, priceW, price_us, population_us
# end_mean: "available" (as rangestat does) or "full" (only complete five-year windows)
# first_term: TRUE keeps the base-year term in the running sum, as the authors' lines do
# weights: "base" (the 1987 wage bill share, the line the authors' code uses) or "lagged" (last year's share, the line they keep and
#   do not use; the first year has no weight and Stata's collapse leaves it out). "lagged" is read by weights_diagnosis.R only.
# bad_price: "missing" (as Stata does) or "no_substitution" (the industry's labor share change is kept, substitution is 0)
decompose <- function(panel, base_year, growth, sigma = 0.8, end_mean = "available", first_term = TRUE, bad_price = "missing", weights = "base") {
  p <- panel[order(panel$id, panel$year), ]
  years <- sort(unique(p$year)); ids <- unique(p$id)
  stopifnot(years[1] == base_year, all(diff(years) == 1), nrow(p) == length(years) * length(ids), !anyDuplicated(p[c("id", "year")]))
  n <- length(years); y <- match(p$year, years)
  # one matrix per variable: rows are years, columns are industries
  m <- function(v) matrix(as.numeric(p[[v]]), nrow = n)
  VA <- m("vadded"); WB <- m("comp"); R <- m("priceR"); W <- m("priceW")
  first <- !duplicated(p$year); price <- as.numeric(p$price_us)[first][order(y[first])]; pop <- as.numeric(p$population_us)[first][order(y[first])]
  d <- function(X) rbind(NA_real_, X[-1, , drop = FALSE] - X[-n, , drop = FALSE])   # Stata's d. within an industry
  at_base <- function(X) matrix(X[1, ], n, ncol(X), byrow = TRUE)

  gdp   <- rowSums(VA, na.rm = TRUE)                                   # 55   M87 51
  wbill <- rowSums(WB, na.rm = TRUE)                                   # 57   M87 53
  log_gdp   <- ln(gdp * price / pop)                                   # 63   M87 59
  log_wbill <- ln(wbill * price / pop)                                 # 65   M87 61
  cum_delta_wbill <- 100 * (log_wbill - log_wbill[1])                  # 71   M87 71
  cum_prod_effect <- 100 * (log_gdp - log_gdp[1])                      # 74   M87 74

  gdpsh <- VA / gdp                                                    # 82   M87 87
  labsh <- WB / VA                                                     # 84   M87 89
  base_gdpsh <- at_base(gdpsh)                                         # 86   M87 91
  base_labsh <- at_base(labsh)                                         # 89   M87 94
  comp_actual  <- rowSums(gdpsh * labsh, na.rm = TRUE)                 # 97   M87 101
  comp_counter <- rowSums(base_gdpsh * labsh, na.rm = TRUE)            # 99   M87 103
  cum_composition <- 100 * (ln(comp_actual) - ln(comp_counter))        # 101  M87 105

  L <- function(X) matrix(ln(X), nrow = n)
  substitution <- (1 - sigma) * (1 - base_labsh) * (d(L(W)) - d(L(R)) - growth)   # 107-113  M87 111-117
  if (bad_price == "no_substitution") { hole <- is.na(substitution); hole[1, ] <- FALSE; substitution[hole] <- 0 }
  task_content <- d(L(labsh)) - substitution                                      # 115      M87 119

  # rangestat (mean), interval(year -2 2), by industry                             # 139      M87 125
  mean5 <- t(sapply(seq_len(n), function(t) {
    w <- (t - 2):(t + 2); inside <- w[w >= 1 & w <= n]
    x <- task_content[inside, , drop = FALSE]; k <- colSums(!is.na(x))
    out <- colSums(x, na.rm = TRUE) / ifelse(k == 0, NA, k)
    if (end_mean == "full") out[k < 5] <- NA
    out
  }))
  zero_if_missing <- function(X) { X[is.na(X)] <- 0; X }
  displacement  <- pmin(zero_if_missing(mean5), 0)                     # 142  M87 128
  reinstatement <- pmax(zero_if_missing(mean5), 0)                     # 145  M87 131

  base_share <- WB[1, ] / wbill[1]                                     # 196  M87 135
  share <- if (weights == "lagged") rbind(NA_real_, (WB / wbill)[-n, , drop = FALSE]) else matrix(base_share, n, ncol(WB), byrow = TRUE)   # 197 M87 136, or 196
  wsum <- function(X) rowSums(X * share, na.rm = TRUE)                 # 198  M87 137: collapse (sum) [iw=base_share]
  cumulate <- function(x) { if (!first_term) x[1] <- 0; out <- 100 * cumsum(x); out[1] <- 0; out }   # 206-209  M87 144-147

  series <- data.frame(year = years, cum_delta_wbill_us = cum_delta_wbill, cum_prod_effect_wbill = cum_prod_effect,
    cum_composition = cum_composition, cum_substitution_i = cumulate(wsum(substitution)), cum_task_content_i = cumulate(wsum(task_content)),
    cum_task_negative_5yr = cumulate(wsum(displacement)), cum_task_positive_5yr = cumulate(wsum(reinstatement)))
  list(series = series, base_share = base_share, ids = ids, years = years, task_content = task_content)
}

# Gap between the observed change of the wage bill and the sum of the four effects, per year
identity_gap <- function(s) s$cum_delta_wbill_us - (s$cum_prod_effect_wbill + s$cum_composition + s$cum_substitution_i + s$cum_task_content_i)
