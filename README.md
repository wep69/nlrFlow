# nlrFlow

**Integrated scientific workflows for nonlinear regression in R — fluxos de trabalho científicos
integrados para regressão não linear em R.**

[![Versão](https://img.shields.io/badge/vers%C3%A3o-1.1.0-blue)](https://github.com/wep69/nlrFlow)
[![Licença](https://img.shields.io/badge/licen%C3%A7a-MIT-green)](LICENSE)
[![R](https://img.shields.io/badge/R-%3E%3D%204.2.0-276DC3)](https://cran.r-project.org/)

O **nlrFlow** reúne, em uma única API auditável, o ciclo completo de uma análise de regressão não
linear: escolha de modelo e de valores iniciais, ajuste por mínimos quadrados (nativo e
Levenberg-Marquardt), comparação e seleção de modelos, intervalos de confiança e de predição,
diagnóstico, bootstrap, modelos mistos, quantílica e resistente, descoberta automática de modelos,
validação de candidatos e relatórios reprodutíveis. Cada objeto carrega proveniência, contrato de
amostra e diagnósticos explícitos, em vez de esconder as decisões de modelagem.

**Sumário**

- [Instalação](#instalação)
- [Nine examples, from basic to advanced](#nine-examples-from-basic-to-advanced)
- [Dependências opcionais](#dependências-opcionais)
- [Documentação](#documentação)
- [Citação e licença](#citação-e-licença)
- [Estado da versão](#estado-da-versão)

---

## Instalação

### Requisitos

| Item | Observação |
|---|---|
| R >= 4.2.0 | exigido pelo `DESCRIPTION` |
| `remotes` | instalador usado abaixo (`install.packages("remotes")`) |
| Rtools45 (Windows) | necessário apenas para dependências com código compilado (`brms`, `rstan`, `rxode2`…) |
| Pandoc | necessário para construir as vinhetas em HTML (já incluído no RStudio) |
| Julia >= 1.10 | opcional, apenas para o backend SciML |

A instalação a partir do GitHub exige o pacote `remotes`. Em repositório público não é necessário
token; se aparecer erro de autenticação, configure `GITHUB_PAT` (ou `usethis::gh_token_help()`).

### 1. Instalação básica (recomendada)

Instala o pacote e as dependências obrigatórias (`Depends` + `Imports`). As vinhetas não são
construídas nesse modo — o texto completo fica disponível pelo site do repositório e pelo
`?nlrFlow`.

```r
install.packages("remotes")
remotes::install_github("wep69/nlrFlow")
```

### 2. Instalação com as vinhetas

Constrói as 48 vinhetas localmente durante a instalação. Como o build das vinhetas avalia código,
as dependências de vinheta precisam estar presentes — por isso `dependencies = TRUE`.

```r
remotes::install_github(
  "wep69/nlrFlow",
  build_vignettes = TRUE,      # constrói as 48 vinhetas
  dependencies    = TRUE,      # instala todas as Suggests (opcional e pesado)
  upgrade         = "ask"      # ver a seção 6
)
```

> **Atenção:** `dependencies = TRUE` instala todas as dependências sugeridas, incluindo `brms`,
> `rstan`, `rxode2` e `nlmixr2`. Isso pode levar bastante tempo e exige Rtools no Windows. Para
> instalar apenas o necessário, use a seção 4 e instale os pacotes opcionais sob demanda.

### 3. Instalação mínima

```r
remotes::install_github(
  "wep69/nlrFlow",
  dependencies = c("Depends", "Imports"),
  upgrade      = "never"
)
```

### 4. Instalação de uma versão específica

```r
# pela tag do lançamento anterior
remotes::install_github("wep69/nlrFlow@v1.0.2", build_vignettes = TRUE, dependencies = TRUE)

# por um commit exato
remotes::install_github("wep69/nlrFlow@v1.0.2")
```

### 5. Atualizar os pacotes existentes

O argumento `upgrade` controla o que fazer quando uma dependência já está instalada:

| `upgrade` | Comportamento |
|---|---|
| `"ask"` | pergunta antes de atualizar cada dependência (padrão interativo) |
| `"always"` | atualiza todas as dependências desatualizadas |
| `"never"` | nunca atualiza; usa o que já está instalado e falha se faltar |
| `"default"` | decide por dependência, priorizando estabilidade |

```r
# atualizar tudo o que estiver desatualizado ao instalar o nlrFlow
remotes::install_github("wep69/nlrFlow", upgrade = "always")

# atualizar todos os pacotes instalados que têm versão mais nova no repositório
remotes::update_packages()

# reinstalar o nlrFlow forçando a substituição da versão atual
remotes::install_github("wep69/nlrFlow", force = TRUE, upgrade = "always")
```

### 6. Verificar a instalação

```r
library(nlrFlow)
packageVersion("nlrFlow")        # 1.1.0
length(vignette(package = "nlrFlow")$results[, 1])   # 48 com build_vignettes = TRUE
nl_models()                      # modelos disponíveis
```

Instalação verificada neste repositório, em R 4.6.2 no Windows 11:

| Caminho | Tempo | Vinhetas |
|---|---|---|
| `dependencies = c("Depends","Imports")` | 0,8 min | 0 |
| `build_vignettes = TRUE, dependencies = TRUE` | 2,4 min¹ | 48 |

¹ Tempo medido com as dependências de vinheta já presentes na biblioteca; em máquina limpa, `dependencies = TRUE` inclui a compilação de `brms`/`rstan` e pode levar dezenas de minutos.

---

## Nine examples, from basic to advanced

All are self-contained: each block loads the package, obtains or simulates the data with declared truth, and produces the table and the figure. Q1 refers to the target journal's classification. Tables and figures come from the actual execution (clean session, 9/9).

### Example 1 — basic: Gompertz fit

A simple fit with a journal table and figure.

```r
library(nlrFlow); library(ggplot2)
d <- nl_data("okra_growth_means")
fit <- nl_fit(data = d, model = "gompertz", response = "fruit_length",
              predictor = "day_after_flowering", engine = "nls")
print(nl_table(fit, type = "parameters", style = "journal"))
p <- nl_plot(fit, color = "#0F766E", xlab = "Days after flowering",
             ylab = "Fruit length (cm)") +
  labs(title = "Example 1 - Gompertz: okra fruit growth")
ggsave("man/figures/README-ex1.png", p, width = 7, height = 4.2, dpi = 300)
```

| Parameter | Estimate [95% CI] | SE |
|---|---|---|
| Asym | 18.170 [17.228; 19.113] | 0.399 |
| k | 0.440 [0.311; 0.569] | 0.055 |
| xmid | 3.684 [3.178; 4.190] | 0.214 |

![Example 1](man/figures/README-ex1.png)

> **Reading the numbers:** The asymptote is 18.17 cm and the inflection occurs at 3.68 days; `k = 0.44`/day governs the approach. Wald intervals with 7 df — with 10 means, bootstrap/profile intervals are preferable for the final uncertainty (Examples 3 and 5).

### Example 2 — basic: comparing models and derived quantities

Selection by AICc and named derived estimands (`nl_derive()`).

```r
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
```

| Model | AICc | AICc weight | ΔAICc | RMSE |
|---|---|---|---|---|
| Richards | 16.1 | 0.975 | 0.0 | 0.155 |
| Logistic | 23.4 | 0.025 | 7.3 | 0.350 |
| Gompertz | 37.1 | <0.001 | 21.0 | 0.694 |

| Derived quantity (Richards) | Estimate |
|---|---|
| Inflection (days) | 5.52 |
| AGRmax (cm/day) | 3.05 |
| t50 — midpoint of the range (days) | 5.23 |
| AUC on the grid (cm·day) | 362.9 |

![Example 2](man/figures/README-ex2.png)

> **Reading the numbers:** Richards wins with weight 0.975, but AICc does not prove a mechanism: the fourth parameter requires a declared interpretation. The maximum rate is 3.05 cm/day near day 5.5; t50 is the midpoint of the observed range, not half the asymptote.

### Example 3 — same function in three varieties, bootstrap intervals

Declared planted truth in the code; case bootstrap R = 499 per variety, percentile intervals.

```r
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
```

| Variety | Asym [bootstrap CI] | xmid [bootstrap CI] | scal [bootstrap CI] |
|---|---|---|---|
| V1 | 15.97 [15.82; 16.10] | 6.00 [5.88; 6.10] | 1.58 [1.48; 1.68] |
| V2 | 18.79 [18.57; 19.05] | 7.86 [7.73; 7.97] | 2.16 [2.05; 2.25] |
| V3 | 22.11 [21.92; 22.30] | 6.96 [6.89; 7.05] | 1.94 [1.86; 2.02] |

![Example 3](man/figures/README-ex3.png)

> **Reading the numbers:** The intervals recover the planted truth (Asym 16/19/22; xmid 6/8/7; scal 1.6/2.2/1.9) with 499/499 valid resamples in each variety. V3 has the largest final size; V2 is the latest and has the smoothest transition (largest scal).

### Example 4 — Bayesian (Laplace, declared priors)

Local Gaussian posterior approximation via `nl_bayes_approx()`; no Stan/brms, declared σ = 0.5 cm.

```r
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
```

| Parameter | Posterior mode | 95% credible interval |
|---|---|---|
| Asym (cm) | 18.16 | [17.71; 18.62] |
| k (/day) | 0.442 | [0.379; 0.515] |
| xmid (days) | 3.69 | [3.41; 3.97] |

![Example 4](man/figures/README-ex4.png)

> **Reading the numbers:** The credible band tracks the means without extrapolating the asymptote. With a weak prior, the Asym mode moves only 18.164 → 18.170: the conclusion is dominated by the data, not by the prior. Laplace is a local approximation — it does not replace MCMC when the posterior is asymmetric.

### Example 5 — detailed diagnostics

Diagnostics, case-by-case influence, identifiability and curvature for the Richards fit.

```r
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
```

| Metric | Value |
|---|---|
| RMSE | 0.155 |
| Cor(normal score) | 0.936 |
| Cor(residual, fitted) | 0.039 |
| Most influential cases (max. relative shift) | case 3: 0.79; case 4: 0.54; case 5: 0.19 |
| Identifiability | Asym local; xmid/scal/nu weakly identified (max. cor. ≈ 0.96) |
| RMS curvature, intrinsic / parameter effects | 0.059 / 1.694 (critical 0.470) |

![Example 5](man/figures/README-ex5.png)

> **Reading the numbers:** The fit is good (RMSE 0.155), but the shape is weakly identified: xmid, scal and nu are highly correlated and the parameter-effects curvature exceeds the critical value — Wald intervals for the shape are not reliable; use profile/bootstrap intervals. The varying residual-scale warning suggests a variance function.

### Example 6 — quantile mixed

Executed native robust route (random Asym deviation by cultivar×block); the classical SAEM route `nl_quantile_mixed()` requires qrNLMM and is declared in the code.

```r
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
```

| τ | Asym | xmid | scal | SD of Asym deviation |
|---|---|---|---|---|
| 0.1 | 18.25 | 53.17 | 9.55 | 0.43 |
| 0.5 | 19.24 | 51.58 | 10.00 | 0.50 |
| 0.9 | 20.80 | 49.96 | 10.46 | 0.46 |

![Example 6](man/figures/README-ex6.png)

> **Reading the numbers:** The asymptote rises from quantile 0.1 to 0.9 (18.25 → 20.80 Mg/ha) and the inflection comes earlier (53.2 → 50.0 days): high-performing plots grow more and earlier. This is a penalised sensitivity estimator, with no frequentist covariance — do not read it as a marginal quantile.

### Example 7 — parameters varying by individual fruit

24 simulated fruits with declared truth; random Asym, k and xmid by fruit (`nl_mixed()`).

```r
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
```

| Fixed effect | Estimate [95% CI] |
|---|---|
| Asym (cm) | 18.18 [17.64; 18.72] |
| k (/day) | 0.366 [0.342; 0.391] |
| xmid (days) | 5.17 [4.92; 5.43] |

| Random component | SD among fruits |
|---|---|
| Asym | 1.33 cm |
| k | 0.058 /day |
| xmid | 0.63 days |
| Residual | 0.34 cm |

![Example 7](man/figures/README-ex7.png)

> **Reading the numbers:** Variation among fruits is mainly in final size (SD 1.33 cm) and earliness (SD 0.63 day), recovering the planted truth (1.2 cm; 0.7 day). The individual curves (green) spread around the population curve (red) without crossing implausibly.

### Example 8 — soil ODE: carbon in two pools

L → S system with stabilised fraction h; planted truth kL = 0.06, kS = 0.004, h = 0.35. Local interval from the sensitivity Jacobian (automatic covariance withheld by the package: `withheld`, declared).

```r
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
```

| Parameter | Estimate [local 95% CI] | Planted |
|---|---|---|
| kL (/day) | 0.0597 [0.0578; 0.0616] | 0.060 |
| kS (/day) | 0.00399 [0.00344; 0.00463] | 0.004 |
| h | 0.352 [0.307; 0.397] | 0.35 |
| Half-life L | 11.6 [11.2; 12.0] days | 11.6 |
| Half-life S | 174 [150; 202] days | 173 |

![Example 8](man/figures/README-ex8.png)

> **Reading the numbers:** The labile pool empties with a half-life of ~12 days, feeding the stable pool, which first rises and then decays slowly (half-life ~174 days). About 35% of the labile carbon is stabilised; the remainder is respired. kS is the least precise parameter — 60 days of incubation barely cover its scale.

### Example 9 — advanced: fitted equation and pseudo-R2 on the plot

The Richards equation is rendered with plotmath from the estimated coefficients themselves (never typed by hand, so it cannot drift from the fit), together with the centred pseudo-R2, `1 - SSE/SST`, its adjusted form and the RMSE.

```r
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
```

| Parameter | Estimate [95% CI] | SE |
|---|---|---|
| Asym | 17.887 [17.667; 18.107] | 0.090 |
| xmid | 6.466 [5.860; 7.072] | 0.248 |
| scal | 1.002 [0.724; 1.280] | 0.114 |
| nu | 2.562 [1.456; 3.668] | 0.452 |

| Goodness of fit (10 means) | Value |
|---|---|
| SSE | 0.239 |
| SST (centred) | 339.128 |
| pseudo-R2 = 1 - SSE/SST | 0.9993 |
| Adjusted pseudo-R2 | 0.9989 |
| RMSE | 0.155 cm |

![Example 9](man/figures/README-ex9.png)

> **Reading the numbers:** The rendered equation is the fitted Richards curve: asymptote 17.887 cm, location 6.466 days, scale 1.002 days and shape nu = 2.562 (nu > 1 makes the rise asymmetric, steeper before the plateau than a logistic with the same scale). Pseudo-R2 = 0.9993 says the curve leaves only 0.07% of the centred variation of the 10 means unexplained — but read it with care: it is a descriptive measure on means (each averaging 53 fruits), not the R2 of a linear model, it has no F test, and averaging inflates it relative to fruit-level data. Report it beside the RMSE (0.155 cm, on the response scale) and the diagnostics of Example 5, never alone; model choice still belongs to AICc/CV (Example 2).

---

## Dependências opcionais

O pacote depende apenas de `stats`, `utils`, `graphics`, `magrittr` e `digest`. Os demais recursos
usam pacotes sugeridos, instalados sob demanda:

| Recurso | Pacote |
|---|---|
| Gráficos (`nl_plot`, `nl_save_plot`) | `ggplot2` |
| Motor Levenberg-Marquardt (`engine = "nlsLM"`, padrão) | `minpack.lm` |
| Ajuste com múltiplos inícios | `nls.multstart`, `GA` |
| Modelos mistos (exemplo 4) | `nlme` |
| Regressão quantílica e resistente | `quantreg`, `robustbase` |
| Modelos dinâmicos (ODE) e SciML | `deSolve`, `rxode2`, `nlmixr2` |
| Bayesiano (`nl_bayes`, `nl_sbc`, `nl_loo`) | `brms`, `rstan`, `posterior`, `loo` |
| Relatórios e tabelas editoriais | `gt`, `writexl`, `webshot2` |

Os nove exemplos usam apenas `ggplot2` (além das dependências obrigatórias), `MASS` no exemplo 4
e `nlme` no exemplo 7.

```r
# instalar apenas o que os exemplos precisam
install.packages(c("ggplot2", "nlme", "minpack.lm"))

# ou instalar todas as sugestões de uma vez
install.packages(
  c("ggplot2", "nlme", "minpack.lm", "MASS", "quantreg", "robustbase", "deSolve",
    "nls.multstart", "GA", "gt", "writexl", "jsonlite", "knitr", "rmarkdown")
)
```

## Documentação

- `?nlrFlow` — visão geral e índice de funções.
- `?nl_fit`, `?nl_compare`, `?nl_select`, `?nl_boot`, `?nl_mixed`, `?nl_discover` — pontos de
  entrada por tarefa.
- 48 vinhetas (`vignette(package = "nlrFlow")`), em inglês com tutorial em português, de fundamentos a SciML,
  passando por bootstrap, quantílica, miscelânea, PIML e interpretação.
- Cada função documenta contrato de amostra, limites de extrapolação e o que **não** é afirmado.
- Cheatsheet no tema dos infográficos (Paleta D Contraste editorial) com as 102 funções exportadas: `inst/cheatsheets/nlrFlow-cheatsheet.pdf` (e `.md`).
- Infográficos densos em inglês (20 painéis, cobertura 102/102): `inst/infographics/image-en/` — atlas em `inst/infographics/image-en/nlrFlow-infographics-en-1.1.0-atlas.pdf`.
- Manual: três exemplos discrepantes autossuficientes por função exportada (102/102), com referências verificadas.

## Citação e licença

```r
citation("nlrFlow")
```

> Pereira, W. E.; Pereira Martinez, M. H. (2026). *nlrFlow: Integrated Scientific Workflows for
> Nonlinear Regression in R*. R package, versão 1.1.0.

Licença **MIT**. Veja [LICENSE](LICENSE).

## Estado da versão

- **1.1.0** incorpora a auditoria de modernização sem quebrar a API: motores opt-in (`gslnls`/`nlsr`/`drcte`), modelos novos no registro (27), bootstrap REB/wild gamma/fallback contado, Bayes Pathfinder/priors por escala/priorsense/SBC, interpretação e identificabilidade nomeadas, apresentação no padrão mixedFlowR (cor com salvaguardas, tabelas journal, `tidy()`/`glance()`, alt text) e três exemplos discrepantes autossuficientes por função exportada (102/102) com referências no manual.
- **1.0.1** corrigiu `nl_mixed()`, que não estimava efeito fixo qualitativo quando a coluna de tratamento vinha como texto (caso de todas as bases do pacote).
- **1.0.2** corrige os onze achados da auditoria de API: `nl_rtmb()` agora converge, `nl_bayes_compare()` aceita o `standata()` do brms atual, `nl_ode_fit()` não aborta mais por falha de passo do otimizador e `nl_wizard()` passou a funcionar sem interação com `model =`.
- Verificação local em R 4.6.2 (Windows 11): 500 blocos de teste e 4.115 expectativas, **0 falhas e
  0 erros**; `R CMD check --as-cran` com **0 ERROR e 0 WARNING** e 3 NOTEs documentadas; 48 vinhetas
  em HTML e PDF; 139 figuras auditadas por SHA-256.
- Verificação externa no **win-builder** (R-release e R-devel) concluída; os resultados são
  registrados no repositório.
- O pacote **ainda não foi submetido ao CRAN**; esta versão é distribuída pelo GitHub.

```r
# problemas e sugestões
# https://github.com/wep69/nlrFlow/issues
```

