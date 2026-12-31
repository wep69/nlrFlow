library(nlrFlow); library(ggplot2)
# Quantile mixed run through the native robust route (smoothed pinball +
# ridge penalty on the random deviations; declared sensitivity
# estimator, no frequentist covariance). The classical SAEM route is
# nl_quantile_mixed(..., tau = 0.5) with the optional qrNLMM engine.
a <- nl_data("agronomy_growth")
a$group <- interaction(a$cultivar, a$block, drop = TRUE)
fits <- lapply(c(.1, .5, .9), function(tau)
  nl_quantile_mixed_robust(biomass_Mg_ha ~ Asym / (1 + exp((xmid - day) / scal)),
                           a, c(Asym = 19, xmid = 52, scal = 11), "group",
                           random_params = "Asym", tau = tau, lambda = 1))
tab <- do.call(rbind, lapply(seq_along(fits), function(i) {
  f <- fits[[i]]
  data.frame(tau = c(.1, .5, .9)[i], as.list(f$coefficients),
             sd_Asym_deviation = sd(f$random_effects[, "Asym"]),
             pinball = f$objective_components[["smooth_pinball"]])
}))
print(tab, row.names = FALSE)
nd <- expand.grid(day = seq(20, 105, length.out = 120), tau = c(.1, .5, .9))
nd$fit <- with(merge(nd, tab, by = "tau"), Asym / (1 + exp((xmid - day) / scal)))
p <- ggplot(a, aes(day, biomass_Mg_ha)) +
  geom_point(alpha = .35, colour = "#1F2937", size = 1.4) +
  geom_line(data = nd, aes(day, fit, colour = factor(tau)), linewidth = 1) +
  scale_colour_manual(values = c("0.1" = "#DC2626", "0.5" = "#0F766E", "0.9" = "#1F2937")) +
  labs(title = "Example 6 - Robust quantile mixed: tau 0.1 / 0.5 / 0.9",
       x = "Day", y = "Biomass (Mg/ha)", colour = "tau") + theme_bw()
ggsave("man/figures/README-ex6.png", p, width = 7, height = 4.2, dpi = 300)
