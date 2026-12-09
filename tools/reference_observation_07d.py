"""Independent mathematical checks, not execution of the R implementation."""
from pathlib import Path
import sys,csv
import numpy as np
from scipy.special import log_ndtr
from scipy.integrate import quad
from scipy.stats import norm, truncnorm
from scipy.optimize import minimize, minimize_scalar
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=False)
checks=[]; attempts=[]
def check(case,label,a,b,tol=1e-8):
    err=abs(float(a)-float(b));passed=np.isfinite(err) and err<=tol*max(1,abs(b))
    checks.append([case,label,a,b,err,tol,'PASS' if passed else 'FAIL'])
def lp(l,u):
    if l>=0: a,b=log_ndtr(-l),log_ndtr(-u)
    else: a,b=log_ndtr(u),log_ndtr(l)
    return a+np.log(-np.expm1(b-a))
# Independent quadrature on shifted density prevents underflow in far tails.
for l,u in [(-np.inf,np.inf),(-np.inf,-12),(-40,-39.5),(-15,-14.99),(-5,-4),(-1,1),(-.0001,.0001),(0,1),(4,5),(10,11),(15,15.001),(39.5,40),(12,np.inf)]:
    m=max(l,min(0,u)); q=quad(lambda x: np.exp(-.5*(x-m)*(x+m)),l,u,epsabs=1e-12,epsrel=1e-11)[0]
    ref=np.log(q)+norm.logpdf(m)
    check(f'interval:{l}:{u}','log_probability',lp(l,u),ref,1e-10)
    check(f'interval:{l}:{u}','symmetry',lp(l,u),lp(-u,-l),1e-10)
# Exact and selected observations: log density conditional on inclusion.
for l,u,y in [(-np.inf,np.inf,.5),(-np.inf,0,-.2),(0,np.inf,.5),(-1,2,1),(10,11,10.1),(-12,-11,-11.2)]:
    check(f'trunc:{l}:{u}','conditional log density',norm.logpdf(y)-lp(l,u),truncnorm.logpdf(y,l,u),1e-10)
# Functional EIV linear reference: profile latent x analytically, then compare
# joint optimization to the profile solution for three error regimes.
rng=np.random.default_rng(20261207)
for j,(sx,sy) in enumerate([(.08,.3),(.4,.3),(.3,.7)]):
    x=np.linspace(1,8,24); xo=x+rng.normal(0,sx,len(x)); y=1.2+2*x+rng.normal(0,sy,len(x))
    sxv=sx*np.linspace(.8,1.2,len(x)); syv=sy*np.linspace(1.2,.8,len(x))
    def profile(b):
        a,c=b; return np.sum((y-a-c*xo)**2/(syv**2+c*c*sxv**2))/2
    def joint(z):
        a,c=z[:2]; t=z[2:]; r=(y-a-c*(xo+sxv*t))/syv
        return .5*(r@r+t@t)
    def grad(z):
        a,c=z[:2]; t=z[2:]; xt=xo+sxv*t; r=(y-a-c*xt)/syv
        return np.r_[-np.sum(r/syv),-np.sum(r*xt/syv),t-c*sxv*r/syv]
    pr=minimize(profile,[1.,2.],method='BFGS',options={'gtol':1e-6}); jo=minimize(joint,np.r_[1.,2.,np.zeros(len(x))],jac=grad,method='BFGS',options={'gtol':1e-7})
    attempts.extend([[f'eiv{j}','profile',pr.success,pr.fun,str(pr.message)],[f'eiv{j}','joint',jo.success,jo.fun,str(jo.message)]])
    check(f'eiv{j}','objective',jo.fun,pr.fun,1e-8)
    for k in range(2):check(f'eiv{j}',f'beta{k}',jo.x[k],pr.x[k],2e-6)
    a,c=jo.x[:2]; latent=xo+c*sxv**2*(y-a-c*xo)/(syv**2+c*c*sxv**2)
    check(f'eiv{j}','latent max difference',np.max(abs(xo+sxv*jo.x[2:]-latent)),0,1e-6)
# Fully observed Gaussian MLE: analytical linear LS and ML variance versus numerical fit.
for j in range(3):
    x=np.linspace(0,3,40); y=2+1.5*x+rng.normal(0,.3+ .2*j,len(x)); X=np.c_[np.ones(len(x)),x]
    b=np.linalg.lstsq(X,y,rcond=None)[0]; sd=np.sqrt(np.mean((y-X@b)**2))
    def obj(z):return -np.sum(norm.logpdf(y,X@z[:2],np.exp(z[2])))
    def grad(z):
        r=y-X@z[:2]; v=np.exp(2*z[2]);return np.r_[-X.T@r/v,len(y)-r@r/v]
    f=minimize(obj,[1.,1.,0.],jac=grad,method='BFGS',options={'gtol':1e-7})
    attempts.append([f'exact{j}','normal ML',f.success,f.fun,str(f.message)])
    for k in range(2):check(f'exact{j}',f'beta{k}',f.x[k],b[k],1e-6)
    check(f'exact{j}','sigma',np.exp(f.x[2]),sd,1e-6)
    check(f'exact{j}','objective',f.fun,obj(np.r_[b,np.log(sd)]),1e-9)
# Mixed censoring log likelihood reference using quadrature, including missing placeholders.
for status,l,u,y in [('none',-np.inf,np.inf,.2),('left',-np.inf,-2,np.nan),('right',3,np.inf,np.nan),('interval',8,9,np.nan),('interval',-2,1,np.nan)]:
    a=norm.logpdf(y) if status=='none' else lp(l,u)
    b=norm.logpdf(y) if status=='none' else np.log(quad(norm.pdf,l,u,epsabs=1e-25)[0])
    check(status+str(l),'row log likelihood',a,b,1e-9)
for name,header,rows in [('07D_reference_checks.csv',['case','check','computed','reference','absolute_error','relative_tolerance','status'],checks),('07D_reference_attempts.csv',['case','method','optimizer_success','objective','message'],attempts)]:
    with (out/name).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(c[-1]=="PASS" for c in checks)}/{len(checks)} checks; {sum(a[2] for a in attempts)}/{len(attempts)} optimizer flags successful')
assert all(c[-1]=='PASS' for c in checks)
