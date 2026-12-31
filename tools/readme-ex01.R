library(nlrFlow); library(ggplot2)
d <- nl_data("okra_growth_means")
fit <- nl_fit(data = d, model = "gompertz", response = "fruit_length",
              predictor = "day_after_flowering", engine = "nls")
print(nl_table(fit, type = "parameters", style = "journal"))
p <- nl_plot(fit, color = "#0F766E", xlab = "Days after flowering",
             ylab = "Fruit length (cm)") +
  labs(title = "Example 1 - Gompertz: okra fruit growth")
ggsave("man/figures/README-ex1.png", p, width = 7, height = 4.2, dpi = 300)
