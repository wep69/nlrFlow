library(nlrFlow); library(ggplot2)
d <- nl_data("okra_growth_means")
fits <- nl_fit_many(d, "fruit_length", "day_after_flowering",
                    c("logistic", "gompertz", "richards"), engine = "nls")
sel <- nl_select(fits, criterion = "AICc")
print(attr(sel, "selection_table"))
print(nl_derive(sel)$summary[, c("quantity", "estimate", "estimand")])
nd <- data.frame(day_after_flowering = seq(1, 25, length.out = 120))
cur <- do.call(rbind, lapply(names(fits$fits), function(m)
  data.frame(day = nd$day_after_flowering, model = m,
             fitted = nl_predict(fits$fits[[m]], newdata = nd)$.fitted)))
p <- ggplot(d, aes(day_after_flowering, fruit_length)) +
  geom_point(colour = "#1F2937", size = 2.2) +
  geom_line(data = cur, aes(day, fitted, colour = model), linewidth = .9) +
  scale_colour_manual(values = c(logistic = "#0F766E", gompertz = "#DC2626",
                                 richards = "#1F2937")) +
  labs(title = "Example 2 - Model comparison by AICc",
       x = "Days after flowering", y = "Fruit length (cm)", colour = "Model") +
  theme_bw()
ggsave("man/figures/README-ex2.png", p, width = 7, height = 4.2, dpi = 300)
