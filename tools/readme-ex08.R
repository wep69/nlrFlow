library(nlrFlow); library(ggplot2)
# Soil ODE: carbon in two pools (labile L -> stable S,
# fraction h stabilised; the remainder respired). Declared planted truth:
# kL = 0.06/day, kS = 0.004/day, h = 0.35, L0 = 40, S0 = 60 (Mg/ha).
set.seed(20261231); times <- seq(0, 60, by = 5)
kL <- .06; kS <- .004; h <- .35
L <- 40 * exp(-kL * times)
S <- 60 * exp(-kS * times) + h * kL * 40 * (exp(-kS * times) - exp(-kL * times)) / (kL - kS)
obs <- data.frame(time = rep(times, 2), state = rep(c("L", "S"), each = length(times)),
                  value = c(L, S) + rnorm(2 * length(times), 0, .6), sd = .6)
func <- function(t, y, p)
  list(unname(c(-exp(p[[1]]) * y[1], p[[3]] * exp(p[[1]]) * y[1] - exp(p[[2]]) * y[2])))
o <- nl_ode_fit(c(L = 40, S = 60), times, func,
                c(log_kL = log(.04), log_kS = log(.008), h = .25), obs)
est <- o$coefficients
# Local interval (known SD): covariance from the sensitivity Jacobian.
J <- do.call(rbind, lapply(seq_along(times), function(i)
  o$trajectory$sensitivity[i, , ]))
se <- sqrt(diag(solve(crossprod(J) / .6^2)))
print(o$covariance_status)
tab <- data.frame(parameter = c("kL (1/day)", "kS (1/day)", "h (stabilised fraction)",
                                "half-life L (days)", "half-life S (days)"),
                  estimate = c(exp(est[1]), exp(est[2]), est[3],
                               log(2) / exp(est[1]), log(2) / exp(est[2])),
                  lower = c(exp(est[1] - 1.96 * se[1]), exp(est[2] - 1.96 * se[2]),
                            est[3] - 1.96 * se[3], log(2) / exp(est[1] + 1.96 * se[1]),
                            log(2) / exp(est[2] + 1.96 * se[2])),
                  upper = c(exp(est[1] + 1.96 * se[1]), exp(est[2] + 1.96 * se[2]),
                            est[3] + 1.96 * se[3], log(2) / exp(est[1] - 1.96 * se[1]),
                            log(2) / exp(est[2] - 1.96 * se[2])))
print(tab, row.names = FALSE)
sol <- as.data.frame(o$trajectory$solution)
long <- rbind(data.frame(time = sol$time, pool = "Labile (L)", fit = sol$L),
              data.frame(time = sol$time, pool = "Stable (S)", fit = sol$S))
obs$pool <- ifelse(obs$state == "L", "Labile (L)", "Stable (S)")
p <- ggplot(long, aes(time, fit, colour = pool)) +
  geom_line(linewidth = 1) +
  geom_point(data = obs, aes(time, value, colour = pool), size = 1.6) +
  scale_colour_manual(values = c("Labile (L)" = "#DC2626", "Stable (S)" = "#0F766E")) +
  labs(title = "Example 8 - Soil ODE: labile and stable carbon",
       x = "Incubation days", y = "Carbon (Mg/ha)", colour = "Pool") + theme_bw()
ggsave("man/figures/README-ex8.png", p, width = 7, height = 4.2, dpi = 300)
