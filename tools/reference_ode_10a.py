"""Independent SciPy IVP references; does not execute nlrFlow or deSolve."""
from pathlib import Path
import csv
import numpy as np
from scipy.integrate import solve_ivp
from scipy.linalg import expm
p=Path(__file__).resolve().parents[1]/'inst/metadata/validation_10A';p.mkdir(exist_ok=True)
checks=[]; refs=[]; metrics=[]
def check(name,ok):
    checks.append((name,'PASS' if ok else 'FAIL')); assert ok,name
T=np.array([0.,.1,.3,1.,2.,5.,10.,20.,30.])
A=np.array([[-.2,0.],[.2,0.]])
S=np.array([[-1000.,0.],[0.,-.1]])
scenarios=[
 ('logistic',T,np.array([1.]),lambda t,y:.3*y*(1-y/20),lambda t:np.array([20/(1+19*np.exp(-.3*t))]),None),
 ('mineralization',T,np.array([100.]),lambda t,y:-.03*y,lambda t:np.array([100*np.exp(-.03*t)]),None),
 ('two_pool',T,np.array([100.,0.]),lambda t,y:A@y,lambda t:expm(A*t)@np.array([100.,0.]),np.array([1.,1.])),
 ('stiff',T,np.array([1.,2.]),lambda t,y:S@y,lambda t:expm(S*t)@np.array([1.,2.]),None),
 ('forcing',T,np.array([2.]),lambda t,y:-.5*y+np.sin(t),lambda t:np.array([2*np.exp(-.5*t)+(.5*np.sin(t)-np.cos(t)+np.exp(-.5*t))/1.25]),None),
 ('backward',np.array([10.,9.,7.,4.,0.]),np.array([2.]),lambda t,y:-.03*y,lambda t:np.array([2*np.exp(-.03*(t-10))]),None)]
for name,t,y,fun,exact,inv in scenarios:
    truth=np.stack([exact(x) for x in t]); check(name+' initial',np.allclose(truth[0],y,rtol=0,atol=1e-12))
    for i,ti in enumerate(t):
        for j in range(len(y)): refs.append((name,ti,j+1,truth[i,j]))
    for method in ['LSODA','Radau']:
        coarse=solve_ivp(fun,(t[0],t[-1]),y,t_eval=t,method=method,rtol=1e-6,atol=1e-6)
        fine=solve_ivp(fun,(t[0],t[-1]),y,t_eval=t,method=method,rtol=1e-8,atol=1e-8)
        check(name+method+' success',coarse.success and fine.success)
        check(name+method+' grid',np.array_equal(coarse.t,t) and np.array_equal(fine.t,t))
        a,b=coarse.y.T,fine.y.T
        err=float(np.max(abs(b-truth))); ratio=float(np.max(abs(a-b)/(1e-5+1e-4*np.maximum(abs(a),abs(b)))))
        check(name+method+' exact',np.allclose(b,truth,rtol=1e-6,atol=1e-6))
        check(name+method+' refinement',ratio<=1)
        check(name+method+' sign contract',np.min(b)<-1e-6 if name=='forcing' else np.min(b)>=-1e-6)
        if inv is not None: check(name+method+' mass',np.allclose(b@inv,y@inv,rtol=0,atol=1e-8))
        metrics.append((name,method,err,ratio))
for fn,header,rows in [('10A_checks.csv',['check','status'],checks),('10A_exact.csv',['scenario','time','state_index','exact'],refs),('10A_metrics.csv',['scenario','solver','max_abs_error_refined','max_scaled_difference'],metrics)]:
    with (p/fn).open('w',newline='') as f: w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{len(checks)}/{len(checks)} independent checks; {len(metrics)} solver pairs; {len(refs)} analytic values')
