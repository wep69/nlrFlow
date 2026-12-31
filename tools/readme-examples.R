# README examples (executed in clean session, Fase H)

# ---- Example 1 ----
library(nlrFlow)

d <- nl_data("okra_growth_means")
fit <- nl_fit(data = d, model = "gompertz",
              response = "fruit_length", predictor = "day_after_flowering",
              engine = "nls")

fit
nl_table(fit, type = "parameters")
nl_plot(fit, xlab = "Dias após a florada", ylab = "Comprimento do fruto (cm)")

# ---- Example 2 ----
library(nlrFlow)
library(ggplot2)

d <- nl_data("okra_growth_means")
fits <- nl_fit_many(d, "fruit_length", "day_after_flowering",
                    c("logistic", "gompertz", "richards"), engine = "nls")

sel <- nl_select(fits, criterion = "AICc")
attr(sel, "selection_table")     # tabela de seleção

# curvas ajustadas dos três modelos sobre os dados
nd <- data.frame(day_after_flowering =
                   seq(min(d$day_after_flowering), max(d$day_after_flowering), length.out = 120))
cur <- do.call(rbind, lapply(names(fits$fits), function(m) {
  p <- nl_predict(fits$fits[[m]], newdata = nd)
  data.frame(dia = nd$day_after_flowering, modelo = m, ajuste = p$.fitted)
}))

ggplot(d, aes(day_after_flowering, fruit_length)) +
  geom_point(size = 2.2) +
  geom_line(data = cur, aes(x = dia, y = ajuste, colour = modelo), linewidth = 0.9) +
  labs(x = "Dias após a florada", y = "Comprimento do fruto (cm)", colour = "Modelo") +
  theme_bw()

# ---- Example 3 ----
library(nlrFlow)

d <- nl_data("okra_growth_means")
fit <- nl_fit(data = d, model = "richards",
              response = "fruit_length", predictor = "day_after_flowering",
              engine = "nls")

nl_diagnose(fit)                                  # RMSE, correlação normal, ACF, avisos

set.seed(20261209)
bt <- nl_boot(fit, R = 1000)                      # bootstrap de casos
nl_confint(fit, method = "bootstrap", boot = bt)  # intervalo percentil

nl_plot(fit, interval = "prediction",
        xlab = "Dias após a florada", ylab = "Comprimento do fruto (cm)")

# ---- Example 4 ----
library(nlrFlow)
library(ggplot2)

a <- nl_data("agronomy_growth")

m <- nl_mixed(biomass_Mg_ha ~ Asym / (1 + exp(-k * (day - xmid))), a,
              fixed  = list(Asym ~ cultivar, k ~ 1, xmid ~ 1),
              random = Asym ~ 1 | block,
              start  = c(18, 1, 1, .09, 52))

nl_table(m, type = "parameters")   # efeitos fixos com IC de Wald
nlme::VarCorr(m$fit)               # componentes de variância (bloco e resíduo)

# comparação com o modelo agrupado (sem efeito aleatório)
pooled <- nl_fit(data = a, model = "logistic", response = "biomass_Mg_ha",
                 predictor = "day", engine = "nls")
stats::AIC(m$fit, pooled$fit)

# figura: curvas populacionais por cultivar (nlme nível 0)
nd <- expand.grid(day = seq(min(a$day), max(a$day), length.out = 120),
                  cultivar = unique(a$cultivar), block = a$block[1])
nd$fit <- as.numeric(stats::predict(m$fit, newdata = nd, level = 0))

ggplot(a, aes(day, biomass_Mg_ha)) +
  geom_point(alpha = .35, size = 1.5) +
  geom_line(data = nd, aes(x = day, y = fit, colour = cultivar), linewidth = 1) +
  labs(x = "Dia", y = "Biomassa (Mg/ha)", colour = "Cultivar") +
  theme_bw()

# ---- Example 5 ----
library(nlrFlow)
library(ggplot2)

s <- subset(nl_data("soil_p_sorption"), soil_class == "Clayey")

# 1) descoberta: ajusta os candidatos e devolve a tabela comparativa
disc <- nl_discover(s, "sorbed_P_mg_kg", "solution_P_mg_L",
                    c("langmuir", "freundlich"), engine = "nls")
disc$table

# 2) validação do candidato escolhido contra restrições declaradas
best <- disc$fits[[which.min(disc$table$AICc)]]
v <- nl_validate_candidate(best, "solution_P_mg_L",
                           list(positive = TRUE, monotonic = "increasing"))
v$pass
v$checks

# 3) comparação com validação cruzada k-fold
nl_compare(disc$fits, cv = TRUE, k = 5, seed = 20261209)

# figura
nd <- data.frame(solution_P_mg_L =
                   seq(min(s$solution_P_mg_L), max(s$solution_P_mg_L), length.out = 120))
cur <- do.call(rbind, lapply(names(disc$fits), function(m) {
  p <- nl_predict(disc$fits[[m]], newdata = nd)
  data.frame(P = nd$solution_P_mg_L, modelo = m, ajuste = p$.fitted)
}))
ggplot(s, aes(solution_P_mg_L, sorbed_P_mg_kg)) +
  geom_point(size = 2.2) +
  geom_line(data = cur, aes(x = P, y = ajuste, colour = modelo), linewidth = .9) +
  labs(x = "P em solução (mg/L)", y = "P sorvido (mg/kg)", colour = "Modelo") +
  theme_bw()
