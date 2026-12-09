# 15L: no silent nonfinite Wald endpoints, including native NLME.
.nl_wald_endpoints <- function(estimate,se,q) {
  if(!is.numeric(estimate)||!is.null(dim(estimate))||!length(estimate)||any(!is.finite(estimate))||
     !is.numeric(se)||!is.null(dim(se))||length(se)!=length(estimate)||any(!is.finite(se)|se<=0)||
     !is.numeric(q)||length(q)!=1L||!is.finite(q)||q<=0)
    stop("Invalid estimate, standard error or critical value; Wald intervals unavailable.",call.=FALSE)
  lo <- estimate-q*se; hi <- estimate+q*se
  if(any(!is.finite(lo)|!is.finite(hi)))
    stop("Nonfinite Wald endpoints; rescale or use a separately justified method.",call.=FALSE)
  list(lower=unname(lo),upper=unname(hi))
}
