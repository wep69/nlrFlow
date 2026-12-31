library(nlrFlow); library(ggplot2)
# Declared planted truth: 24 fruits, random individual parameters.
set.seed(20261231); day <- c(2, 4, 6, 8, 10, 14, 18, 24)
fr <- do.call(rbind, lapply(1:24, function(i) {
  A <- rnorm(1, 18, 1.2); k <- exp(rnorm(1, log(.35), .18)); xm <- rnorm(1, 5, .7)
  data.frame(fruit = factor(i), day = day,
             len = A * exp(-exp(-k * (day - xm))) + rnorm(length(day), 0, .35))
}))
m <- nl_mixed(len ~ Asym * exp(-exp(-k * (day - xmid))), fr,
              fixed = list(Asym ~ 1, k ~ 1, xmid ~ 1),
              random = Asym + k + xmid ~ 1 | fruit, start = c(18, .35, 5))
print(nl_table(m, type = "parameters"))
print(nlme::VarCorr(m$fit))
re <- nlme::ranef(m$fit); print(round(apply(re, 2, sd), 3))
nd <- expand.grid(day = seq(2, 24, length.out = 100), fruit = factor(1:24))
nd$fit <- as.numeric(stats::predict(m$fit, newdata = nd, level = 1))
pop <- data.frame(day = seq(2, 24, length.out = 100), fruit = factor(1))
pop$fit <- as.numeric(stats::predict(m$fit, newdata = pop, level = 0))
p <- ggplot(fr, aes(day, len, group = fruit)) +
  geom_point(alpha = .3, colour = "#1F2937", size = 1) +
  geom_line(data = nd, aes(day, fit, group = fruit), colour = "#5EEAD4", alpha = .7) +
  geom_line(data = pop, aes(day, fit), colour = "#DC2626", linewidth = 1.2) +
  labs(title = "Example 7 - Parameters by fruit (red = population)",
       x = "Days after flowering", y = "Length (cm)") + theme_bw()
ggsave("man/figures/README-ex7.png", p, width = 7, height = 4.2, dpi = 300)
