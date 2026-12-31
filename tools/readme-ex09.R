library(nlrFlow); library(ggplot2)
# Advanced: fitted equation and pseudo-R2 rendered on the plot.
# Pseudo-R2 here is the centred descriptive measure
# 1 - SSE/SST, with SST around the mean of the observed means;
# it is not the R2 of a linear model and carries no F test.
d <- nl_data("okra_growth_means")
fit <- nl_fit(data = d, model = "richards", response = "fruit_length",
              predictor = "day_after_flowering", engine = "nls")
cf <- coef(fit)
y <- d$fruit_length
yhat <- nl_predict(fit, newdata = d)$.fitted
sse <- sum((y - yhat)^2); sst <- sum((y - mean(y))^2)
pseudo_r2 <- 1 - sse / sst
pseudo_r2_adj <- 1 - (sse / (length(y) - length(cf))) /
  (sst / (length(y) - 1))
rmse <- sqrt(mean((y - yhat)^2))
print(nl_table(fit, type = "parameters", style = "journal"))
print(data.frame(metric = c("n means", "SSE", "SST (centred)",
                            "pseudo-R2", "adjusted pseudo-R2", "RMSE (cm)"),
                 value = c(length(y), sse, sst, pseudo_r2,
                           pseudo_r2_adj, rmse)), row.names = FALSE)
grid <- data.frame(day_after_flowering = seq(0, 26, length.out = 200))
grid$fit <- nl_predict(fit, newdata = grid)$.fitted
# Fitted equation rendered with plotmath from the estimated
# coefficients (never typed by hand, so it cannot drift from the fit).
eq <- bquote(hat(y) == frac(.(round(cf[["Asym"]], 3)),
             (1 + exp(frac(.(round(cf[["xmid"]], 3)) - x,
                           .(round(cf[["scal"]], 3)))))^
               (1 / .(round(cf[["nu"]], 3)))))
lab <- bquote(pseudo - R^2 == .(round(pseudo_r2, 4)) ~~
              (adjusted ~ .(round(pseudo_r2_adj, 4))) ~~
              RMSE == .(round(rmse, 3)) ~ cm)
p <- ggplot(d, aes(day_after_flowering, fruit_length)) +
  geom_line(data = grid, aes(day_after_flowering, fit),
            colour = "#0F766E", linewidth = 1.1) +
  geom_point(colour = "#1F2937", size = 2.4) +
  annotate("label", x = 25.5, y = 4.6,
           label = paste(deparse(eq), collapse = ""),
           parse = TRUE, hjust = 1, size = 4.2,
           fill = "#FFFBEB", colour = "#1F2937") +
  annotate("label", x = 25.5, y = 1.7,
           label = paste(deparse(lab), collapse = ""),
           parse = TRUE, hjust = 1, size = 4.2,
           fill = "#FFFBEB", colour = "#DC2626") +
  labs(title = "Example 9 - Richards with fitted equation and pseudo-R2",
       x = "Days after flowering", y = "Fruit length (cm)") +
  theme_bw()
ggsave("man/figures/README-ex9.png", p, width = 7, height = 4.2, dpi = 300)
