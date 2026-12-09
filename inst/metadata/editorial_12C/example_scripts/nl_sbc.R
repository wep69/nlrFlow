prior <- function() c(A = rnorm(1))
sim <- function(theta) rnorm(1, theta[1], 1)
exact <- function(data, n_draws, seed) {
  list(draws = cbind(A = rnorm(n_draws, data/2, sqrt(.5))),
       status = "ok", dependence = "iid")
}
a <- nl_sbc(prior, sim, list(exact = exact), n_sim = 30, n_draws = 19)
# Discrete parameter: randomized ties are necessary.
p <- function() c(z = rbinom(1, 1, .4))
b <- nl_sbc(p, function(theta) 0, list(exact = function(data, n_draws, seed)
  list(draws = cbind(z = rbinom(n_draws, 1, .4)), status = "ok",
       dependence = "iid")), n_sim = 30, n_draws = 19)
# Nonlinear saturation curve with known shape and unknown amplitude.
g <- 1 - exp(-.3 * (1:6))
cfit <- function(data, n_draws, seed) {
  v <- 1/(1 + sum(g^2))
  list(draws = cbind(A = rnorm(n_draws, v*sum(g*data), sqrt(v))),
       status = "ok", dependence = "iid")
}
c <- nl_sbc(prior, function(theta) rnorm(6, theta[1]*g, 1),
  list(exact = cfit), n_sim = 30, n_draws = 19,
  quantity = function(theta, data) c(end = theta[1]*g[6]))
