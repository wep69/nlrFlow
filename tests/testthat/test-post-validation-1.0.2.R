# Regressão: 1.0.2 — os onze achados da auditoria de API
#
# Cada bloco abaixo falhava em 1.0.1 e deve continuar passando. Onde a dependência
# é opcional o teste é pulado, mas nunca silenciado: skip_if_not_installed registra.

test_that("F01: nl_rtmb converge com nlminb e devolve parametros finitos", {
  skip_if_not_installed("RTMB")
  # objetivo trivial: falhava sempre em 1.0.1 porque .nl_optim_ok exigia opt$value
  fit <- nl_rtmb(function(p) sum((p$x - 3)^2), list(x = 0))
  expect_s3_class(fit, "nlr_rtmb_fit")
  expect_identical(fit$optimization$convergence, 0L)
  expect_equal(unname(fit$optimization$par), 3, tolerance = 1e-4)
  expect_true(all(is.finite(fit$optimization$par)))
})

test_that("F01: nl_rtmb aceita o contrato de optim e de nlminb", {
  opt_optim <- list(par = c(1, 2), value = 0.5, convergence = 0L)
  opt_nlminb <- list(par = c(1, 2), objective = 0.5, convergence = 0L)
  expect_true(nlrFlow:::.nl_optim_ok(opt_optim))
  expect_true(nlrFlow:::.nl_optim_ok(opt_nlminb))
  expect_false(nlrFlow:::.nl_optim_ok(list(par = c(1, 2), convergence = 0L)))
  expect_false(nlrFlow:::.nl_optim_ok(list(par = c(1, NA), objective = 0.5, convergence = 0L)))
  expect_false(nlrFlow:::.nl_optim_ok(list(par = c(1, 2), objective = Inf, convergence = 0L)))
  expect_false(nlrFlow:::.nl_optim_ok(list(par = c(1, 2), objective = 0.5, convergence = 1L)))
})

test_that("F02: identidade aceita Y unidimensional e recusa formato ambiguo", {
  d <- data.frame(y = c(1, 3, 2), x = 1:3, row.names = letters[1:3])
  # brms >= 2.20 devolve standata()$Y como array 1-d
  expect_s3_class(nlrFlow:::.nl_loo_native_rows(d, d, list(N = 3L, Y = array(d$y, 3)), "y"),
                  "data.frame")
  expect_s3_class(nlrFlow:::.nl_loo_native_rows(d, d, list(N = 3L, Y = d$y), "y"),
                  "data.frame")
  # matriz verdadeira continua ambigua
  expect_error(nlrFlow:::.nl_loo_native_rows(d, d, list(N = 3L, Y = matrix(d$y, ncol = 1)), "y"),
               "likelihood-row identity")
  # valores divergentes, comprimento errado e N errado continuam recusados
  expect_error(nlrFlow:::.nl_loo_native_rows(d, d, list(N = 3L, Y = rev(d$y)), "y"),
               "likelihood-row identity")
  expect_error(nlrFlow:::.nl_loo_native_rows(d, d, list(N = 3L, Y = d$y[1:2]), "y"),
               "likelihood-row identity")
  expect_error(nlrFlow:::.nl_loo_native_rows(d, d, list(N = 4L, Y = d$y), "y"),
               "likelihood-row identity")
})

test_that("F03: nl_ode_fit nao aborta quando um passo do otimizador falha no solver", {
  skip_if_not_installed("deSolve")
  t <- 0:10
  f <- function(t, y, p) list(exp(p[[1]]) * y * (1 - y / 20))
  d <- data.frame(time = t, state = "B", value = 20 / (1 + 19 * exp(-.2 * t)), sd = .1)
  fit <- nl_ode_fit(c(B = 1), t, f, c(logr = log(.1)), d)
  expect_s3_class(fit, "nlr_ode_fit")
  expect_true(is.finite(fit$objective))
  expect_true(all(is.finite(fit$coefficients)))
  # o caminho documentado continua sendo o mesmo: grades menores e decrescentes
  expect_s3_class(nl_ode_fit(c(B = 1), t[1:7], f, c(logr = log(.1)), d[1:7, ]), "nlr_ode_fit")
  expect_s3_class(nl_ode_fit(c(B = 1), rev(t), f, c(logr = log(.1)), d[11:1, ]), "nlr_ode_fit")
})

test_that("F03: falha de solver e classificada como tentativa descartavel, nao erro fatal", {
  skip_if_not_installed("deSolve")
  t <- 0:10
  # RHS que estoura para parametros grandes reproduz o erro de integracao
  f <- function(t, y, p) list(exp(p[[1]]) * y * (1 - y / 20))
  d <- data.frame(time = t, state = "B", value = 20 / (1 + 19 * exp(-.2 * t)), sd = .1)
  fit <- nl_ode_fit(c(B = 1), t, f, c(logr = log(.1)), d, control = list(maxit = 30L))
  expect_true(all(is.finite(fit$gradient)))
})

test_that("F03: deSolve ausente e erro claro de dependencia, nao tentativa descartavel", {
  skip_if(requireNamespace("deSolve", quietly = TRUE),
          "deSolve installed: missing-dependency path not exercised")
  t <- 0:10
  f <- function(t, y, p) list(exp(p[[1]]) * y * (1 - y / 20))
  d <- data.frame(time = t, state = "B", value = 20 / (1 + 19 * exp(-.2 * t)), sd = .1)
  expect_error(nl_ode_fit(c(B = 1), t, f, c(logr = log(.1)), d), "deSolve")
})

test_that("F08: nl_wizard valida a entrada e nao laco infinito fora de sessao interativa", {
  d <- nl_data("okra_growth_means")
  # colunas invalidas falham alto, com mensagem util
  expect_error(nl_wizard(data = d, response = "nao_existe",
                         predictor = "day_after_flowering"), "Unknown response column")
  expect_error(nl_wizard(data = d, response = "fruit_length",
                         predictor = "nao_existe"), "Unknown predictor column")
  # sem sessao interativa e sem os tres argumentos: erro claro em vez de repeticao infinita
  expect_error(nl_wizard(), "needs an interactive session")
  expect_error(nl_wizard(data = d, response = "fruit_length"), "needs an interactive session")
})

test_that("F10: nl_cache_info fala por message() e devolve o estado do cache", {
  expect_message(info <- nl_cache_info(), "cache")
  expect_type(info, "list")
  expect_true(all(c("directory", "entries", "bytes") %in% names(info)))
})

test_that("F04/F05: exemplos de RTMB sao autossuficientes", {
  skip_if_not_installed("RTMB")
  d <- subset(nl_data("agronomy_growth"), cultivar == "C1")
  obj <- function(p) {
    mu <- p$A / (1 + exp(-p$k * (d$day - p$tm)))
    -sum(RTMB::dnorm(d$biomass_Mg_ha, mu, exp(p$ls), log = TRUE))
  }
  fit <- nl_rtmb(obj, list(A = 18, k = .08, tm = 50, ls = 0))
  expect_s3_class(fit, "nlr_rtmb_fit")
  expect_true(all(is.finite(fit$optimization$par)))
})
