# Regressão: 1.0.1 — efeito fixo qualitativo em nl_mixed()
#
# Defeito: nl_data() entrega colunas de tratamento como character (cultivar,
# management, water_regime) e nlme::nlme exige factor para montar a matriz de
# contrastes. Toda especificação de efeito fixo qualitativo falhava com
# "graus de liberdade insuficientes para definir contrastes".

test_that("nl_mixed() estima efeito fixo qualitativo mesmo com coluna character", {
  a <- nl_data("agronomy_growth")
  expect_type(a$cultivar, "character")
  m <- nl_mixed(biomass_Mg_ha ~ Asym / (1 + exp(-k * (day - xmid))), a,
                fixed = list(Asym ~ cultivar, k ~ cultivar, xmid ~ 1),
                random = Asym ~ 1 | block,
                start = c(18, 1, 1, .09, .01, .01, 52))
  expect_s3_class(m, "nlrfit")
  expect_identical(m$engine, "nlme")
  # 3 níveis de cultivar em Asym + 3 em k + 1 xmid = 7 efeitos fixos
  expect_equal(length(nlme::fixef(m$fit)), 7L)
  tb <- nl_table(m, type = "parameters")
  expect_equal(nrow(tb), 7L)
  expect_true(all(is.finite(tb$estimate)))
  expect_true(all(is.finite(tb$se)))
})

test_that("nl_mixed() registra quais colunas character viraram fator", {
  s <- nl_data("soil_infiltration")
  expect_type(s$management, "character")
  m <- nl_mixed(cumulative_infiltration_mm ~ Vmax * time_min / (Km + time_min), s,
                fixed = list(Vmax ~ management, Km ~ management),
                random = Vmax ~ 1 | block,
                start = c(100, 20, 30, 25, 5, 5))
  expect_s3_class(m, "nlrfit")
  expect_identical(m$metadata$character_as_factor, "management")
  expect_equal(nrow(nl_table(m, type = "parameters")), 6L)
})

test_that("nl_mixed() nao registra conversao quando as colunas ja sao fator", {
  a <- nl_data("agronomy_growth")
  a$cultivar <- factor(a$cultivar)
  m <- nl_mixed(biomass_Mg_ha ~ Asym / (1 + exp(-k * (day - xmid))), a,
                fixed = Asym + k + xmid ~ 1,
                random = Asym ~ 1 | block,
                start = c(Asym = 18, k = .09, xmid = 52))
  expect_s3_class(m, "nlrfit")
  expect_length(m$metadata$character_as_factor, 0L)
  expect_equal(nrow(nl_table(m, type = "parameters")), 3L)
})

test_that("nl_mixed() valida entrada antes de chamar o backend", {
  a <- nl_data("agronomy_growth")
  expect_error(nl_mixed("nao e formula", a), "must be a formula")
  expect_error(nl_mixed(biomass_Mg_ha ~ Asym, data.frame()), "non-empty data frame")
  expect_error(
    nl_mixed(biomass_Mg_ha ~ Asym / (1 + exp(-k * (day - xmid))), a,
             fixed = Asym + k + xmid ~ 1, random = Asym ~ 1 | block),
    "must supply initial fixed-effect values")
})
