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
- [Cinco exemplos, do básico ao avançado](#cinco-exemplos-do-básico-ao-avançado)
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

## Cinco exemplos, do básico ao avançado

Todos os exemplos são autossuficientes: cada um carrega o pacote, obtém os dados com `nl_data()` e
produz a tabela e a figura mostradas. As tabelas foram extraídas da execução real e as figuras são
os arquivos gerados por elas.

### Exemplo 1 — o ajuste mais simples possível

Um modelo de Gompertz ajustado ao comprimento de frutos de quiabo em função dos dias após a florada,
com erros padrão e intervalos de confiança de Wald.

```r
library(nlrFlow)

d <- nl_data("okra_growth_means")
fit <- nl_fit(data = d, model = "gompertz",
              response = "fruit_length", predictor = "day_after_flowering",
              engine = "nls")

fit
nl_table(fit, type = "parameters")
nl_plot(fit, xlab = "Dias após a florada", ylab = "Comprimento do fruto (cm)")
```

| parameter | estimate | se | lower | upper | method | df | covariance |
|---|---|---|---|---|---|---|---|
| Asym | 18.1700 | 0.3986 | 17.2300 | 19.110 | wald | 7 | model |
| k | 0.4399 | 0.0546 | 0.3108 | 0.569 | wald | 7 | model |
| xmid | 3.6840 | 0.2141 | 3.1780 | 4.190 | wald | 7 | model |

![Ajuste de Gompertz ao comprimento de frutos de quiabo](man/figures/readme-01-fit.png)

> **Leitura dos números:** a assíntota estimada é 18,17 cm [17,23; 19,11] e o ponto de inflexão
> ocorre aos 3,68 dias; `k = 0,44` governa a velocidade de aproximação. São intervalos de Wald
> com 7 graus de liberdade — com poucos pontos, perfil ou bootstrap (Exemplo 3) são preferíveis
> para a incerteza final.

### Exemplo 2 — comparar modelos e escolher por AICc

`nl_fit_many()` ajusta vários modelos à mesma variável resposta; `nl_select()` devolve o ajuste
escolhido com a tabela de seleção como atributo (`selection_table`), contendo AICc, BIC, RMSE, MAE,
peso de Akaike e ΔAICc.

```r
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
```

| model | k | AICc | BIC | RMSE | MAE | peso_AICc | delta_AICc |
|---|---|---|---|---|---|---|---|
| richards | 4 | 16.1 | 2.57 | 0.155 | 0.119 | 9.75e-01 | 0.00 |
| logistic | 3 | 23.4 | 16.60 | 0.350 | 0.253 | 2.50e-02 | 7.33 |
| gompertz | 3 | 37.1 | 30.30 | 0.694 | 0.541 | 2.67e-05 | 21.00 |

![Comparação das curvas dos três modelos](man/figures/readme-02-compare.png)

> **Leitura dos números:** Richards vence com peso de AICc 0,975 e ΔAICc de 7,3 sobre o logístico
> e 21,0 sobre Gompertz — evidência forte, mas seleção por AICc não prova o mecanismo; o quarto
> parâmetro (`nu`) precisa de interpretação biológica declarada.

### Exemplo 3 — incerteza: bootstrap, intervalo de predição e diagnóstico

O modelo de Richards tem quatro parâmetros; aqui a incerteza é estimada por bootstrap de casos,
com intervalo percentil, e o diagnóstico resume o resíduo e a normalidade aproximada.

```r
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
```

Diagnóstico desta execução: **RMSE = 0,1547** e **cor(escore normal) = 0,936**.

| parameter | estimate | method | n_valid | lower | upper | status |
|---|---|---|---|---|---|---|
| Asym | 17.890 | bootstrap-percentile | 498 | 17.7700 | 18.020 | computed |
| xmid | 6.466 | bootstrap-percentile | 498 | 6.1300 | 7.324 | computed |
| scal | 1.002 | bootstrap-percentile | 498 | 0.5218 | 1.190 | computed |
| nu | 2.562 | bootstrap-percentile | 498 | 1.9900 | 5.421 | computed |

![Curva ajustada com faixa de predição](man/figures/readme-03-prediction.png)

> Com `R = 1000` foram aproveitadas 498 reamostras. Quando poucas reamostras são válidas, o próprio
> objeto sinaliza `low_tail_resolution` em vez de devolver um intervalo silenciosamente instável.
>
> **Leitura dos números:** a assíntota é precisa (17,89 [17,77; 18,02]), mas `scal` e `nu` têm
> intervalos largos e assimétricos — a forma da curva é fracamente identificada com 10 médias.
> Intervalos condicionais às 498 reamostras válidas; falhas contadas, nunca descartadas em silêncio.

### Exemplo 4 — dados agrupados: modelo não linear misto com efeito qualitativo

Cultivares entram como efeito qualitativo na assíntota, com bloco como efeito aleatório. O exemplo
extrai os componentes de variância e compara o modelo misto com o ajuste agrupado por AIC. As
colunas de tratamento dos dados vêm como texto e são convertidas em fator por `nl_mixed()` — a
conversão fica registrada em `metadata$character_as_factor`.

```r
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
```

| parameter | estimate | se | lower | upper | method |
|---|---|---|---|---|---|
| Asym.(Intercept) | 18.30000 | 0.236500 | 17.84000 | 18.7600 | NLME native fixed-effect Wald normal |
| Asym.cultivarC2 | 1.42200 | 0.290900 | 0.85180 | 1.9920 | NLME native fixed-effect Wald normal |
| Asym.cultivarC3 | 1.94900 | 0.291000 | 1.37900 | 2.5200 | NLME native fixed-effect Wald normal |
| k | 0.09757 | 0.003186 | 0.09133 | 0.1038 | NLME native fixed-effect Wald normal |
| xmid | 51.84000 | 0.394800 | 51.06000 | 52.6100 | NLME native fixed-effect Wald normal |

| componente | estimativa |
|---|---|
| Bloco (Asym) — desvio-padrão | 0.0000239 |
| Resíduo — desvio-padrão | 0.7708000 |

| modelo | df | AIC |
|---|---|---|
| misto (cultivar + bloco) | 7 | 236.5 |
| pooled (nls) | 4 | 269.5 |

![Curvas populacionais por cultivar no modelo misto](man/figures/readme-04-mixed.png)

> **Leitura dos números:** os cultivares diferem na assíntota (C2 e C3 cerca de 1,4 e 1,9 Mg/ha
> acima de C1) e o modelo misto vence o agrupado por **33 unidades de AIC**. A variância de bloco é
> praticamente nula (desvio-padrão 2,4e-05), então o efeito aleatório não é sustentado pelos dados —
> o ganho vem do efeito de cultivar. Reportar as duas coisas é parte do resultado.

### Exemplo 5 — descoberta, validação e comparação com validação cruzada

O caso mais completo: descoberta automática entre dois modelos de sorção de fósforo, validação do
candidato escolhido contra restrições científicas declaradas e comparação com validação cruzada.

```r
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
```

| model | valid | RMSE | MAE | AICc | CV_RMSE |
|---|---|---|---|---|---|
| langmuir | TRUE | 16.66 | 14.11 | 311.4 | 18.65 |
| freundlich | TRUE | 54.46 | 46.95 | 396.7 | 56.73 |

| check | pass | violations |
|---|---|---|
| finite_predictions | TRUE | 0 |
| positive_response | TRUE | 0 |
| monotonic_increasing | TRUE | 0 |

| model | AICc | RMSE | CV_RMSE | delta_AICc |
|---|---|---|---|---|
| langmuir | 311.4 | 16.66 | 18.64 | 0.00 |
| freundlich | 396.7 | 54.46 | 58.79 | 85.29 |

![Descoberta de modelos para sorção de fósforo](man/figures/readme-05-discovery.png)

> **Leitura dos números:** Langmuir vence em AICc (311,4 contra 396,7) e em validação cruzada
> (CV_RMSE 18,6 contra 58,8), passa nas restrições declaradas (positivo, monotônico) e tem
> interpretação física direta (capacidade máxima de sorção); Freundlich é empírico e extrapola mal.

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

Os cinco exemplos usam apenas `ggplot2` (além das dependências obrigatórias) e, no exemplo 4,
`nlme`.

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

