# The three panels of Figure 5 (or Figure 3), after the graph lines of D87 (244-251, 300-305) and M87 (191-196)
draw_figure <- function(e, m, from, to, file) {
  png(file, width = 1800, height = 2500, res = 220); on.exit(dev.off())
  par(mfrow = c(3, 1), mar = c(2.5, 3, 2.5, 11), las = 1, family = "sans")
  last <- max(e$year)
  panel <- function(s, vars, names, col, lty, title) {
    r <- range(unlist(s[vars])); plot(NA, xlim = c(from, to), ylim = r + c(-0.04, 0.04) * diff(r), xlab = "", ylab = "", bty = "n", main = title, adj = 0, cex.main = 1)
    grid(nx = NA, ny = NULL, col = "grey88", lty = 1); abline(h = 0, col = "grey55")
    end <- unlist(s[nrow(s), vars]); o <- order(end); pos <- end[o]; gap <- 0.06 * diff(r)
    for (i in seq_along(pos)[-1]) if (pos[i] - pos[i - 1] < gap) pos[i] <- pos[i - 1] + gap
    for (i in seq_along(vars)) lines(s$year, s[[vars[i]]], col = col[i], lty = lty[i], lwd = 2, type = "o", pch = 16, cex = 0.45)
    text(last + 0.02 * (to - from), pos, sprintf("%s (%.1f)", names[o], end[o]), col = col[o], xpd = NA, adj = 0, cex = 0.85)
  }
  task <- c("cum_task_positive_5yr", "cum_task_negative_5yr", "cum_task_content_i"); tn <- c("Reinstatement", "Displacement", "Change in task content"); tc <- c("#1f4fd8", "#d9381e", "#c77700")
  span <- paste0(from, "-", last)
  panel(e, c("cum_prod_effect_wbill", "cum_composition", "cum_substitution_i", "cum_task_content_i", "cum_delta_wbill_us"),
        c("Productivity effect", "Composition effect", "Substitution effect", "Change in task content", "Observed wage bill"), c("#2a9d8f", "#1d3557", "#8a6fc9", "#c77700", "#707070"), c(1, 1, 4, 2, 1), paste("Wage bill per person,", span, "(100 x change in log)"))
  panel(e, task, tn, tc, c(1, 1, 2), paste("Change in task content, whole economy,", span))
  panel(m, task, tn, tc, c(1, 1, 2), paste("Change in task content, manufacturing,", span))
}
