library(nlrFlow); library(ggplot2)
# Bayesian by Laplace approximation (nl_bayes_approx): declared priors,
# no Stan/brms. Declared fixed residual sigma = 0.5 cm.
d <- nl_data("okra_growth_means")
neglogpost <- function(p, prior_sd = c(5, 1, 3))
  sum((d$fruit_length - p[1] * exp(-exp(-exp(p[2]) *
        (d$day_after_flowering - p[3]))))^2) / (2 * .5^2) +
  (p[1] - 18)^2 / (2 * prior_sd[1]^2) + p[2]^2 / (2 * prior_sd[2]^2) +
  (p[3] - 4)^2 / (2 * prior_sd[3]^2)
b <- nl_bayes_approx(function(p) neglogpost(p),
                     start = c(Asym = 18, log_k = log(.44), xmid = 3.7))
b_weak <- nl_bayes_approx(function(p) neglogpost(p, c(20, 3, 10)),
                          start = c(Asym = 18, log_k = log(.44), xmid = 3.7))
tab <- data.frame(parameter = c("Asym", "k = exp(log_k)", "xmid"),
                  mode = c(b$fit$mode[1], exp(b$fit$mode[2]), b$fit$mode[3]),
                  lower = c(b$fit$interval[1, 1], exp(b$fit$interval[2, 1]), b$fit$interval[3, 1]),
                  upper = c(b$fit$interval[1, 2], exp(b$fit$interval[2, 2]), b$fit$interval[3, 2]),
                  weak_prior_mode_Asym = c(b_weak$fit$mode[1], NA, NA))
print(tab, row.names = FALSE); print(b$fit$diagnostics$hessian_condition)
set.seed(20261231)
draws <- MASS::mvrnorm(2000, b$fit$mode, b$fit$covariance)
grid <- seq(1, 25, length.out = 100)
cur <- sapply(grid, function(x) quantile(
  draws[, 1] * exp(-exp(-exp(draws[, 2]) * (x - draws[, 3]))), c(.025, .5, .975)))
band <- data.frame(day = grid, lo = cur[1, ], med = cur[2, ], hi = cur[3, ])
p <- ggplot(band, aes(day, med)) +
  geom_ribbon(aes(ymin = lo, ymax = hi), fill = "#5EEAD4", alpha = .45) +
  geom_line(colour = "#0F766E", linewidth = 1) +
  geom_point(data = d, aes(day_after_flowering, fruit_length), colour = "#1F2937") +
  labs(title = "Example 4 - Bayesian (Laplace): median and 95% credible interval",
       x = "Days after flowering", y = "Fruit length (cm)") + theme_bw()
ggsave("man/figures/README-ex4.png", p, width = 7, height = 4.2, dpi = 300)
