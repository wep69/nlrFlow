#!/usr/bin/env python3
"""Independent numerical checks; not an execution of the R implementation."""
import csv, sys
from pathlib import Path
import numpy as np
from scipy.optimize import linprog, minimize
from scipy.special import expit
out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(20261207)
checks=[]; attempts=[]
def check(name, value, tolerance):
    checks.append((name,float(value),float(tolerance),'PASS' if np.isfinite(value) and abs(value)<=tolerance else 'FAIL'))
for tau in [.1,.25,.5,.75,.9]:
    for delta in [.001,.05,.5,2]:
        u=np.r_[-100,-5,-1,0,1,5,100,rng.normal(size=50)]
        raw=np.maximum(tau*u,(tau-1)*u)
        stable=raw+delta*np.log1p(np.exp(-np.abs(u)/delta))
        alt=delta*(tau*np.logaddexp(0,u/delta)+(1-tau)*np.logaddexp(0,-u/delta))
        check(f'loss_equivalence_{tau}_{delta}',np.max(np.abs(stable-alt)),1e-10)
        check(f'bound_{tau}_{delta}',max(0,np.max(stable-raw)-delta*np.log(2),np.max(raw-stable)),1e-10)
        eps=1e-5
        f=lambda v: np.maximum(tau*v,(tau-1)*v)+delta*np.log1p(np.exp(-np.abs(v)/delta))
        check(f'gradient_{tau}_{delta}',np.max(np.abs((f(u+eps)-f(u-eps))/(2*eps)-(tau-expit(-u/delta)))),1e-5)
# Known Km: a nonlinear saturation curve in x, linear in amplitude. Independent LP reference.
for tau in [.1,.5,.9]:
    for rep in range(12):
        x=np.linspace(1,30,60); z=x/(5+x); y=10*z+(0.1+0.05*x)*rng.normal(size=len(x))
        if rep%2: y[::13]+=8
        n=len(y)
        # weighted empirical quantile of y/z; exact finite-sample minimizer
        ix=np.argsort(y/z); a=(y/z)[ix][np.searchsorted(np.cumsum(z[ix]),tau*z.sum())]
        lp=linprog(np.r_[0,np.repeat(tau,n),np.repeat(1-tau,n)],A_eq=np.c_[z,np.eye(n),-np.eye(n)],b_eq=y,bounds=[(None,None)]+[(0,None)]*(2*n),method='highs')
        score=lambda q: np.maximum(tau*(y-q*z),(tau-1)*(y-q*z)).sum()
        check(f'LP_{tau}_{rep}',abs(score(a)-lp.fun) if lp.success else np.inf,1e-7)
        attempts.append(('known_Km_LP',tau,rep,rep%2,lp.success,a,lp.x[0] if lp.success else '',score(a),lp.fun if lp.success else ''))
# Penalized smooth group amplitude; compare parameterization to group amplitudes
for tau in [.25,.5,.75]:
    for lam in [.2,1,5]:
        n=48; g=np.repeat(np.arange(4),12); x=np.tile(np.linspace(1,30,12),4); z=x/(5+x)
        y=(10+np.array([-2,-.5,.5,2])[g])*z+rng.normal(0,.3,n); y[3]+=5; delta=.15
        loss=lambda u: (np.maximum(tau*u,(tau-1)*u)+delta*np.log1p(np.exp(-np.abs(u)/delta))).sum()
        def obj(t):return loss(y-(t[0]+t[1:][g])*z)+lam/2*np.sum(t[1:]**2)
        def grad(t):
            r=(expit(-((y-(t[0]+t[1:][g])*z))/delta)-tau)*z
            return np.r_[r.sum(),np.bincount(g,weights=r,minlength=4)+lam*t[1:]]
        def prof(a):return loss(y-a[g]*z)+lam/2*np.sum((a-a.mean())**2)
        def pgrad(a):
            r=(expit(-(y-a[g]*z)/delta)-tau)*z
            return np.bincount(g,weights=r,minlength=4)+lam*(a-a.mean())
        a=minimize(obj,np.r_[10.,np.zeros(4)],jac=grad,method='BFGS',options={'gtol':1e-8});b=minimize(prof,np.repeat(10.,4),jac=pgrad,method='BFGS',options={'gtol':1e-8})
        check(f'group_objective_{tau}_{lam}',abs(a.fun-b.fun),1e-7)
        check(f'group_parameters_{tau}_{lam}',np.max(np.abs(a.x[0]+a.x[1:]-b.x)),1e-5)
        check(f'group_center_{tau}_{lam}',abs(a.x[1:].sum()),1e-5)
        check(f'group_gradient_{tau}_{lam}',max(np.max(np.abs(grad(a.x))),np.max(np.abs(pgrad(b.x)))),1e-5)
        attempts.append(('penalized_group',tau,lam,1,a.success and b.success,a.x[0],b.x.mean(),a.fun,b.fun))
for name,header,rows in [('07C_reference_checks.csv',['check','absolute_error','tolerance','status'],checks),('07C_reference_attempts.csv',['scenario','tau','rep_or_lambda','contaminated','optimizer_success','estimate_A','estimate_B','objective_A','objective_B'],attempts)]:
    with (out/name).open('w',newline='') as f: w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(z[-1]=="PASS" for z in checks)}/{len(checks)} independent checks; {len(attempts)} numerical attempts; {sum(bool(z[4]) for z in attempts)} optimizer-success flags')
assert all(z[-1]=='PASS' for z in checks)
