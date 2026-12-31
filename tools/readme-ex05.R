library(nlrFlow); library(ggplot2)
d <- nl_data("okra_growth_means")
fit <- nl_fit(data = d, model = "richards", response = "fruit_length",
              predictor = "day_after_flowering", engine = "nls")
dg <- nl_diagnose(fit); inf <- as.data.frame(nl_influence(fit))
id <- nl_identify(fit)$classification
cv <- nl_curvature(fit, curvature_engine = "local")
print(nl_table(fit, type = "diagnostics"))
print(inf[order(-inf$max_relative_shift), ][1:3, ], row.names = FALSE)
print(id[, c("parameter", "status", "max_abs_correlation", "relative_se")], row.names = FALSE)
print(c(rms_intrinsic = cv$rms_intrinsic, rms_parameter_effects = cv$rms_parameter_effects,
        critical = cv$critical_curvature, warnings = paste(dg$warnings, collapse = " | ")))
p <- nl_plot_diagnostics(fit, color = "#0F766E") +
  labs(title = "Example 5 - Detailed diagnostics (Richards)")
ggsave("man/figures/README-ex5.png", p, width = 7.5, height = 5.5, dpi = 300)
