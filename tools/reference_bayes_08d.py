"""Independent analytic/quadrature/simulation references; does not execute R."""
from pathlib import Path
import csv
import numpy as np
from scipy.optimize import minimize, minimize_scalar
from scipy.integrate import quad
from scipy.stats import norm, gamma
from scipy.special import logsumexp
P=Path(__file__).resolve().parents[1]/'inst/metadata/bayes_08D';P.mkdir(exist_ok=True)
checks=[]; results=[]
def ck(name, observed, expected, tol):
    err=abs(float(observed)-float(expected)); checks.append([name,observed,expected,tol,err,'PASS' if err<=tol else 'FAIL'])
def write(name, fields, rows):
    with (P/name).open('w',newline='') as f:
        w=csv.writer(f);w.writerow(fields);w.writerows(rows)
# Conditional amplitude in three nonlinear response shapes, known rate and variance.
x=np.arange(1.,7.); y=np.array([2,4,6,7,8,9.])
for name,g,sigma in [('crop_exponential',1-np.exp(-.3*x),1.),('soil_michaelis',x/(2+x),.7),('physiology_logistic',1/(1+np.exp(-.8*(x-3))),1.4)]:
    v=1/(np.dot(g,g)/sigma**2+.01); m=v*np.dot(g,y)/sigma**2
    f=lambda a: np.sum((y-a*g)**2)/(2*sigma**2)+a*a/200
    opt=minimize_scalar(f,method='brent',options={'xtol':1e-13}); h=.01
    curvature=(f(opt.x+h)+f(opt.x-h)-2*f(opt.x))/h**2
    z=quad(lambda a: np.exp(-(f(a)-f(m))),m-12*np.sqrt(v),m+12*np.sqrt(v))[0]
    qm=quad(lambda a:a*np.exp(-(f(a)-f(m))),m-12*np.sqrt(v),m+12*np.sqrt(v))[0]/z
    qv=quad(lambda a:(a-m)**2*np.exp(-(f(a)-f(m))),m-12*np.sqrt(v),m+12*np.sqrt(v))[0]/z
    ck(name+'_mode',opt.x,m,1e-6);ck(name+'_curvature',curvature,1/v,1e-8);ck(name+'_mean',qm,m,1e-9);ck(name+'_variance',qv,v,1e-9)
    for r in [-2,-1,1,2]:ck(name+f'_probe_{r}',f(m+r*np.sqrt(v))-f(m),r*r/2,1e-10)
    results.append([name,'exact Gaussian Laplace',m,v,m,v,.95,'exact posterior interval mass'])
# Skewed gamma: exact moments on physical scale vs local Gaussian on that scale.
# Reference only; do not apply a Gaussian on a constrained coordinate in the R route.
for a in [2.,5.,20.]:
    b=2.; mode=(a-1)/b; v=(a-1)/b**2
    f=lambda t:b*t-(a-1)*np.log(t)
    h=mode*1e-4; curv=(f(mode+h)+f(mode-h)-2*f(mode))/h**2
    ck(f'gamma_{a}_curvature',curv,1/v,1e-5)
    ck(f'gamma_{a}_mean',gamma.mean(a,scale=1/b),a/b,1e-12)
    ck(f'gamma_{a}_variance',gamma.var(a,scale=1/b),a/b**2,1e-12)
    # Actual unconstrained log coordinate: Jacobian moves the mode to log(a/b).
    z=np.log(a/b); fz=lambda x:b*np.exp(x)-a*x
    o=minimize_scalar(fz,method='brent'); ck(f'gamma_{a}_log_mode',o.x,z,1e-6)
    vk=1/a; ma=np.exp(z+vk/2); va=(np.exp(vk)-1)*np.exp(2*z+vk)
    coverage=gamma.cdf(np.exp(z+1.95996398454*np.sqrt(vk)),a,scale=1/b)-gamma.cdf(np.exp(z-1.95996398454*np.sqrt(vk)),a,scale=1/b)
    results.append([f'gamma_{a}','log-coordinate Laplace transformed',a/b,a/b**2,ma,va,coverage,'exact posterior interval mass'])
# Reverse-KL mean-field Gaussian optimum: variance = 1 / precision diagonal.
for rho in [0.,.5,.9,.99]:
    C=np.array([[1,rho],[rho,1]]); H=np.linalg.inv(C); v=1/np.diag(H)
    def kl(z):
        q=np.exp(z);return .5*(np.dot(np.diag(H),q)-2+np.linalg.slogdet(C)[1]-sum(z))
    o=minimize(kl,[0.,0.],jac=lambda z:.5*(np.diag(H)*np.exp(z)-1),method='BFGS',options={'gtol':1e-11})
    for j in range(2):ck(f'MF_{rho}_{j}',np.exp(o.x[j]),v[j],1e-7)
    ck(f'MF_{rho}_KL',kl(np.log(v)),-.5*np.log(1-rho*rho),1e-10)
    coverage=2*norm.cdf(1.95996398454*np.sqrt(v[0]))-1
    results.append([f'rho_{rho}','meanfield reverse KL',0.,1.,0.,v[0],coverage,'exact posterior interval mass'])
# ABC: normal prior, normal observation. Fixed epsilon finite-target quadrature.
rng=np.random.default_rng(8104); n=600000; theta=rng.normal(0,2,n); sim=theta+rng.normal(size=n); obs=1.5
post_v=.8;post_m=1.2
for eps in [.1,.5,1.]:
    w=lambda t:norm.pdf(t,scale=2)*(norm.cdf(obs+eps-t)-norm.cdf(obs-eps-t))
    a=quad(w,-20,20,epsabs=1e-12)[0]; m=quad(lambda t:t*w(t),-20,20)[0]/a; v=quad(lambda t:(t-m)**2*w(t),-20,20)[0]/a
    exact_a=norm.cdf(obs+eps,scale=np.sqrt(5))-norm.cdf(obs-eps,scale=np.sqrt(5));ck(f'ABC_{eps}_acceptance_exact',a,exact_a,1e-11)
    mask=np.abs(sim-obs)<=eps; k=mask.sum(); tt=theta[mask]
    ck(f'ABC_{eps}_acceptance_MC',mask.mean(),a,5*np.sqrt(a*(1-a)/n));ck(f'ABC_{eps}_mean_MC',tt.mean(),m,5*np.sqrt(v/k));
    fourth=quad(lambda t:(t-m)**4*w(t),-20,20)[0]/a
    ck(f'ABC_{eps}_variance_MC',tt.var(ddof=1),v,5*np.sqrt((fourth-v*v)/k))
    results.append([f'epsilon_{eps}','ABC fixed cutoff quadrature',post_m,post_v,m,v,float(mask.mean()),'simulated acceptance fraction'])
write('08D_reference_checks.csv',['check','observed','expected','tolerance','absolute_error','status'],checks)
write('08D_approximation_metrics.csv',['scenario','method','exact_mean','exact_variance','approx_mean','approx_variance','coverage_or_acceptance','metric_definition'],results)
print(f'{sum(c[-1]=="PASS" for c in checks)}/{len(checks)} independent checks; {len(results)} scenarios')
assert all(c[-1]=='PASS' for c in checks)
