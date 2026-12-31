library(nlrFlow); library(ggplot2)
# Declared planted truth: the same logistic function, three varieties.
set.seed(20261231)
truth <- data.frame(variety = c("V1", "V2", "V3"), Asym = c(16, 19, 22),
                    xmid = c(6, 8, 7), scal = c(1.6, 2.2, 1.9))
d <- do.call(rbind, lapply(seq_len(nrow(truth)), function(i) {
  day <- rep(seq(1, 20, by = 1), each = 3)
  data.frame(variety = truth$variety[i], day = day,
             len = truth$Asym[i] / (1 + exp((truth$xmid[i] - day) / truth$scal[i])) +
               rnorm(length(day), 0, .45))
}))
tab <- do.call(rbind, lapply(split(d, d$variety), function(z) {
  f <- nl_fit(len ~ Asym / (1 + exp((xmid - day) / scal)), z,
              start = list(Asym = 18, xmid = 7, scal = 2), engine = "nls")
  bt <- nl_boot(f, R = 499, type = "case", seed = 20261231)
  ci <- nl_confint(f, method = "bootstrap", boot = bt)
  cbind(variety = z$variety[1], ci[, c("parameter", "estimate", "lower", "upper",
                                       "n_valid", "n_attempted")])
}))
print(tab, row.names = FALSE)
nd <- expand.grid(day = seq(1, 20, length.out = 120), variety = c("V1", "V2", "V3"))
est <- reshape(tab[, c("variety", "parameter", "estimate")], idvar = "variety",
               timevar = "parameter", direction = "wide")
nd$fit <- with(merge(nd, est, by = "variety"),
               estimate.Asym / (1 + exp((estimate.xmid - day) / estimate.scal)))
p <- ggplot(d, aes(day, len, colour = variety)) +
  geom_point(alpha = .45, size = 1.4) +
  geom_line(data = nd, aes(day, fit, colour = variety), linewidth = 1) +
  scale_colour_manual(values = c(V1 = "#0F766E", V2 = "#DC2626", V3 = "#1F2937")) +
  labs(title = "Example 3 - Same logistic in three varieties (bootstrap)",
       x = "Days", y = "Length (cm)", colour = "Variety") + theme_bw()
ggsave("man/figures/README-ex3.png", p, width = 7, height = 4.2, dpi = 300)
