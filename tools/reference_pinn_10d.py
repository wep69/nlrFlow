"""Independent NumPy/SciPy references: not a NeuralPDE training benchmark."""
from pathlib import Path
import csv
import numpy as np
from scipy.integrate import solve_ivp, cumulative_trapezoid
P=Path(__file__).resolve().parents[1]/'inst/metadata/validation_10D';P.mkdir(exist_ok=True)
checks=[]; metrics=[]
def check(case,test,value,tol):
    checks.append(dict(case=case,test=test,error=float(value),tolerance=tol,status='PASS' if np.isfinite(value) and value<=tol else 'FAIL'))
def deriv(t,y):
    a=np.diff(t)[:-1];b=np.diff(t)[1:]
    return b/(a+b)*(y[1:-1]-y[:-2])/a+a/(a+b)*(y[2:]-y[1:-1])/b
for case,t in [('regular',np.linspace(0,3,13)),('irregular',np.array([0,.03,.2,.21,.8,1.7,3.])),('offset',100+np.array([0,.03,.2,.21,.8,1.7,3.]))]:
    x=t-t[0]
    for power in [0,1,2]:
        y=x**power; exact=np.zeros_like(x) if power==0 else power*x**(power-1)
        check(case,f'polynomial_degree_{power}',np.max(abs(deriv(t,y)-exact[1:-1])),1e-11)
for case,y0,f,exact in [('logistic',1.,lambda t,y:.3*y*(1-y/4),lambda t:4/(1+3*np.exp(-.3*t))),('nutrient',.5,lambda t,y:.4*(2-y),lambda t:2-1.5*np.exp(-.4*t))]:
    grid=np.linspace(0,3,201);ref=solve_ivp(f,(0,3),[y0],t_eval=grid,rtol=1e-11,atol=1e-12);truth=exact(grid)
    check(case,'solver_success',int(not ref.success),0); check(case,'analytic_reference',np.max(abs(ref.y[0]-truth)),1e-9)
    mid=(grid[1:]+grid[:-1])/2;h=np.diff(grid)/8
    d1=(exact(mid+h)-exact(mid-h))/(2*h);d2=(exact(mid+h/2)-exact(mid-h/2))/h
    rmse=lambda x:np.sqrt(np.mean(x*x)); err=rmse(d2-f(mid,exact(mid))); delta=rmse(d2-d1)
    check(case,'dense_residual',err,1e-7);check(case,'step_comparison',delta,1e-7)
    # Fake perturbed trajectory preserves initial condition but violates dynamics.
    bad=lambda t:exact(t)+.1*t
    db=(bad(mid+h/2)-bad(mid-h/2))/h; baderr=rmse(db-f(mid,bad(mid)))
    check(case,'detect_perturbation',max(0,.03-baderr),0)
    metrics.append(dict(case=case,reference_max_abs=np.max(abs(ref.y[0]-truth)),physics_rmse=err,perturbed_physics_rmse=baderr,balance_max_abs_cm=''))
# Richards semi-discrete balance, independently assembled using an incidence matrix.
for case,depths in [('richards_thin',np.array([.5,1.,1.8])),('richards_irregular',np.array([10.,20.,35.])),('richards_regular',np.array([5.,10.,15.]))]:
    widths=np.r_[np.diff(depths)[0],np.diff(depths)]; n=len(depths);inc=np.zeros((n,n+1)); i=np.arange(n);inc[i,i]=1;inc[i,i+1]=-1
    def flux(t,u):
        se=np.clip((u-.06)/(.46-.06),1e-6,1-1e-6);m=1-1/1.55;h=-(se**(-1/m)-1)**(1/1.55)/.035;k=.12*np.sqrt(se)*(1-(1-se**(1/m))**m)**2
        rain=.02+.01*t;et=.015+.005*t
        return np.r_[rain,.5*(k[:-1]+k[1:])*(1-np.diff(h)/np.diff(depths)),k[-1]],et
    def rhs(t,u):
        q,et=flux(t,u);sink=np.r_[et,np.zeros(n-1)];return (inc@q-sink)/widths
    def net(t,u):
        q,e=flux(t,u);return q[0]-q[-1]-e
    rng=np.random.default_rng(114)
    for j in range(5):
        u=rng.uniform(.2,.35,n);t=j/5
        check(case,f'instant_balance_{j}',abs(widths@rhs(t,u)-net(t,u)),1e-12)
    t=np.linspace(0,.2,401);ref=solve_ivp(rhs,(0,.2),np.array([.30,.28,.26]),t_eval=t,rtol=1e-10,atol=1e-12,method='Radau')
    check(case,'solver_success',int(not ref.success),0)
    storage=widths@ref.y; fs=np.array([net(tj,uj) for tj,uj in zip(t,ref.y.T)]);err=np.max(abs(storage-storage[0]-cumulative_trapezoid(fs,t,initial=0)))
    check(case,'integrated_balance',err,1e-7);check(case,'bounds',max(0,.06-ref.y.min(),ref.y.max()-.46),0)
    metrics.append(dict(case=case,reference_max_abs='',physics_rmse='',perturbed_physics_rmse='',balance_max_abs_cm=err))
for name,rows in [('10D_checks.csv',checks),('10D_metrics.csv',metrics)]:
    with (P/name).open('w',newline='') as f: w=csv.DictWriter(f,fieldnames=rows[0]);w.writeheader();w.writerows(rows)
print(f"{sum(x['status']=='PASS' for x in checks)}/{len(checks)} checks passed")
for m in metrics: print(m)
assert all(x['status']=='PASS' for x in checks)
