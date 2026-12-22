# Builds the 1987-2016 industry panel again from the BEA and BLS workbooks and two aggregate series in the authors'
# package. Translated from cleaners/clean_bls_mfp.do (CBLS) and cleaners/clean_bea_broad.do (CBEA): only the lines
# that make the columns the decomposition reads.
#
# Files read: raw_data/industry/{GDPbyInd_VA_1947-2017,klemsmfpbymeasure,klemsmfpxgbymeasure}.xlsx,
#   xwalks/master_xwalk.dta, raw_data/aggregates/{population,consumer_price_pce}.dta. Nothing from clean_data/.

cells <- function(file, sheet, range) {          # every cell as text or number, blanks in names kept
  x <- readxl::read_excel(file, sheet = sheet, range = range, col_names = FALSE, col_types = "list", trim_ws = FALSE, .name_repair = "minimal")
  lapply(seq_along(x), function(j) x[[j]])
}
as_text <- function(col) vapply(col, function(z) if (length(z) == 0 || is.na(z[1])) "" else as.character(z[1]), "")
as_num  <- function(col) vapply(col, function(z) if (length(z) == 0 || is.na(z[1])) NA_real_ else suppressWarnings(as.numeric(z[1])), 0)   # destring, force
trim <- function(x) gsub("^ +| +$", "", x); ltrim <- function(x) gsub("^ +", "", x)

# header row, then one row per industry; year columns are checked against the header
wide_to_long <- function(cols, names, year_cols, years, value) {
  head_years <- vapply(cols[year_cols], function(col) as_num(col[1]), 0)
  stopifnot(all(head_years == years))
  out <- do.call(rbind, lapply(seq_along(years), function(k) data.frame(name = names, year = years[k], v = as_num(cols[[year_cols[k]]])[-1])))
  names(out)[3] <- value; out
}

drop_manuf <- c("Manufacturing Sector", " Non-Durable Manufacturing Sector", " Durable Manufactoring Sector")          # CBLS 27-29
drop_other <- c("Agriculture, Forestry, and Fishery", "Mining", "Trade", "Transportation and Warehousing", "Information",
                "Finance, Insurance, and Real Estate", "Services")                                                     # CBLS 38-44

bls_price <- function(pkg, sheet, value) {                                                                             # CBLS 24-51, 118-145
  one <- function(file, range, drop) {
    cols <- cells(file.path(pkg, "raw_data/industry", file), sheet, range)
    long <- wide_to_long(cols, as_text(cols[[2]])[-1], 3:32, 1987:2016, value)
    long <- long[!long$name %in% drop, ]
    if (any(long$name == "")) stop("a row without a title in ", file)
    long
  }
  x <- rbind(one("klemsmfpxgbymeasure.xlsx", "A7:AF56", drop_other), one("klemsmfpbymeasure.xlsx", "A7:AF28", drop_manuf))
  x$name <- ltrim(x$name); names(x)[1] <- "industry_bls"
  stopifnot(!anyDuplicated(x[c("industry_bls", "year")])); x
}

build_panel <- function(pkg) {
  xw <- as.data.frame(haven::read_dta(file.path(pkg, "xwalks/master_xwalk.dta")))[c("industry_bea", "industry_bls", "manufacturing")]
  xw[] <- lapply(xw, function(v) { attributes(v) <- NULL; v })
  stopifnot(nrow(xw) == 61, !anyDuplicated(xw$industry_bea))
  book <- file.path(pkg, "raw_data/industry/GDPbyInd_VA_1947-2017.xlsx")

  va <- cells(book, "VA", "A6:BU108")                                                                                  # CBEA 15-28
  va <- wide_to_long(va, trim(as_text(va[[2]])[-1]), 43:73, 1987:2017, "bea_vadded")                                   # columns AQ to BU

  co <- cells(book, "Components", "A6:AF411")                                                                          # CBEA 33-48
  b <- as_text(co[[2]])[-1]; above <- c("", b[-length(b)])                                                             # B[_n-1], line 35
  co_names <- ifelse(grepl("Compensation", b, fixed = TRUE), above, "")
  comp <- wide_to_long(co, trim(co_names), 3:32, 1987:2016, "bea_comp")
  comp <- comp[comp$name != "", ]

  keep <- function(x) { x <- x[x$name %in% xw$industry_bea, ]; stopifnot(!anyDuplicated(x[c("name", "year")]), length(unique(x$name)) == 61); names(x)[1] <- "industry_bea"; x }
  va <- keep(va); comp <- keep(comp)
  p <- merge(comp, va[va$year != 2017, ], by = c("industry_bea", "year")); stopifnot(nrow(p) == 1830)                 # 51, 56-58
  p$bea_comp <- p$bea_comp / 1000; p$bea_vadded <- p$bea_vadded / 1000                                                 # 66-67
  p <- merge(p, xw, by = "industry_bea")
  for (f in c("population", "consumer_price_pce")) {                                                                   # 71-72
    a <- as.data.frame(haven::read_dta(file.path(pkg, "raw_data/aggregates", paste0(f, ".dta")))); a[] <- lapply(a, as.numeric)
    p <- merge(p, a, by = "year"); stopifnot(nrow(p) == 1830)
  }
  p$industry_bls <- ltrim(p$industry_bls)                                                                              # 80
  for (s in list(c("2-12.2", "bls_R"), c("2-13.2", "bls_W"))) {                                                        # 81, 83
    q <- bls_price(pkg, s[1], s[2]); stopifnot(setequal(q$industry_bls, p$industry_bls))                               # assert(3)
    p <- merge(p, q, by = c("industry_bls", "year")); stopifnot(nrow(p) == 1830)
  }
  p <- p[order(p$industry_bea, p$year), ]
  base <- function(v) v[p$year == 1987][match(p$industry_bea, p$industry_bea[p$year == 1987])]
  p$bls_R_full <- 100 * p$bls_R / base(p$bls_R)                                                                        # 88
  p$bls_W_adj  <- 100 * p$bls_W / base(p$bls_W)                                                                        # 92
  rownames(p) <- NULL
  p[c("industry_bea", "year", "industry_bls", "manufacturing", "bea_vadded", "bea_comp", "bls_R_full", "bls_W_adj", "price_us", "population_us")]
}
