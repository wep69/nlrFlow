# Curve geometry on the requested support. Numerical crossings are not proofs
# of global uniqueness; exact registered-model geometry is used where available.
.nl_grid_geometry <- function(y,x,model=NULL,par=NULL) {
  n <- length(x)
  keys <- c("inflection","AGRmax","t_AGRmax","t50","AUC","ED50","peak_x","peak_y")
  empty <- list(curve=data.frame(x=x,fitted=y,AGR=NA_real_,RGR=NA_real_,second_derivative=NA_real_),
                summary=setNames(rep(NA_real_,length(keys)),keys),inflections=numeric(),half_crossings=numeric(),ed50_crossings=numeric())
  if (length(y)!=n || any(!is.finite(y))) return(empty)
  h <- diff(x); sec <- diff(y)/h; i <- 2:(n-1L)
  # Three-point quadratic interpolation on possibly non-equally spaced grids.
  d1 <- c(sec[1],(h[i]*sec[i-1L]+h[i-1L]*sec[i])/(h[i-1L]+h[i]),tail(sec,1))
  d2 <- c(NA_real_,2*(sec[i]-sec[i-1L])/(h[i-1L]+h[i]),NA_real_)
  rgr <- ifelse(y>0,d1/y,NA_real_)
  roots <- function(v,down=FALSE,noise=0) {
    finite <- which(is.finite(v))
    if (!length(finite)) return(numeric())
    tol <- max(max(abs(v[finite]))*1e-8,noise)
    nz <- finite[abs(v[finite])>tol]
    if (length(nz)<2L) return(numeric())
    a <- head(nz,-1); b <- tail(nz,-1)
    cross <- if(down) v[a]>0 & v[b]<0 else sign(v[a])!=sign(v[b])
    # Do not bridge long flat/undefined intervals and fabricate a root.
    take <- cross & (b-a<=2L)
    a <- a[take]; b <- b[take]
    x[a]-v[a]*(x[b]-x[a])/(v[b]-v[a])
  }
  within <- function(z) sort(unique(z[is.finite(z) & z>min(x) & z<max(x)]))
  inf <- roots(d2,noise=100*.Machine$double.eps*max(abs(y))/min(h)^2)
  peak <- c(NA_real_,NA_real_)
  ed <- numeric()
  exact <- !is.null(model) && !is.null(par)
  if (exact) {
    q <- as.list(par)
    # Only use analytic expressions for the exact registered formula.
    inf <- with(q,switch(model,
      richards=xmid-scal*log(nu),
      gaussian_peak=c(mu-sigma,mu+sigma),
      michaelis_menten=numeric(),quadratic_plateau=numeric(),freundlich=numeric(),
      inf))
    if (model=="substrate_inhibition") {
      px <- sqrt(par[["Km"]]*par[["Ki"]])
      if (px>=min(x) && px<=max(x)) peak <- c(px,par[["Vmax"]]*px/(par[["Km"]]+px+px^2/par[["Ki"]]))
    }
    if (model=="gaussian_peak" && par[["mu"]]>=min(x) && par[["mu"]]<=max(x))
      peak <- c(par[["mu"]],par[["baseline"]]+par[["amplitude"]])
    if (model=="quadratic_plateau") {
      px <- -par[["b1"]]/(2*par[["b2"]])
      if (px>=min(x) && px<=max(x)) peak <- c(px,par[["b0"]]-par[["b1"]]^2/(4*par[["b2"]]))
    }
    if (model=="brain_cousens") {
      # Half of the nominal zero-dose to lower-asymptote response difference,
      # on the descending branch, not half of the hormetic peak.
      target <- (par[["top"]]+par[["bottom"]])/2
      fun <- function(z) par[["bottom"]]+(par[["top"]]-par[["bottom"]]+par[["f"]]*z)/(1+(z/par[["EC50"]])^par[["slope"]])-target
      v <- y-target
      # Exact grid hits included only if the fitted function is decreasing locally.
      for (j in seq_len(n-1L)) {
        if (v[j]>=0 && v[j+1L]<=0 && v[j]>v[j+1L])
          ed <- c(ed,tryCatch(stats::uniroot(fun,x[j+c(0L,1L)],tol=1e-10)$root,error=function(e) NA_real_))
      }
      ed <- sort(unique(ed[is.finite(ed)]))
    }
  }
  inf <- within(inf)
  # Generic t50 retains its historical definition (half grid response range),
  # but requires a unique crossing; never return nearest grid point alone.
  target <- min(y)+(max(y)-min(y))/2
  half <- roots(y-target)
  if (max(y)>min(y)) {
    if (y[1]==target) half <- c(x[1],half)
    if (y[n]==target) half <- c(half,x[n])
  }
  half <- sort(unique(half))
  one <- function(z) if(length(z)==1L) z else NA_real_
  imax <- which.max(d1)
  list(curve=data.frame(x=x,fitted=y,AGR=d1,RGR=rgr,second_derivative=d2),
       summary=setNames(c(one(inf),d1[imax],x[imax],one(half),sum(h*(head(y,-1)+tail(y,-1))/2),one(ed),peak),keys),
       inflections=inf,half_crossings=half,ed50_crossings=ed)
}
