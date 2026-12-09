# Synthetic adapter fixtures (not fitted models):
f <- structure(list(fit=list(par.fixed=c(sx=.2,sy=.1),nll=2,
  convergence=0)),class="nlr_state_space")
nl_error_decompose(f,"sx","sy")
g <- structure(list(fit=list(par.fixed=c(sx=.3),nll=3,
  convergence=0)),class="nlr_state_space")
nl_error_decompose(g,"sx","sy",fixed_parameters=c(sy=.1))
nl_error_decompose(f,process_parameters="sx")
