"""Independent reduced neural-rate reference, not Lux/Julia execution."""
from pathlib import Path
import csv
import numpy as np
from scipy.integrate import solve_ivp
from scipy.optimize import least_squares
out=Path(__file__).resolve().parents[1]/'inst/metadata/validation_10C';out.mkdir(exist_ok=True)
checks=[]; metrics=[]
def check(name,condition):
    checks.append((name,'PASS' if bool(condition) else 'FAIL'))
def run(t,c,y,n,decay,penalty=0.):
    def path(grid,cv,u0,a):
        return solve_ivp(lambda x,u:-decay*u+a*np.tanh(np.interp(x,grid,cv)),(grid[0],grid[-1]),[u0],t_eval=grid,rtol=1e-10,atol=1e-11).y[0]
    scale=max(np.max(np.abs(y[:n])),np.sqrt(np.finfo(float).eps))
    def resid(a):
        return np.r_[(path(t[:n],c[:n],y[0],a[0])-y[:n])/scale/np.sqrt(n),np.sqrt(penalty)*a[0]]
    fit=least_squares(resid,[0.],xtol=1e-12,gtol=1e-12,ftol=1e-12)
    a=fit.x[0]; tr=path(t[:n],c[:n],y[0],a); future=path(t[n-1:],c[n-1:],tr[-1],a)
    return a,np.r_[tr,future[1:]],path(t,c,y[0],0.),scale,fit.success
for name,t,c,decay,a in [('growth',np.arange(10.),np.ones(10)*.8,.2,.6),('irregular',np.array([0.,.4,1.,2.,3.3,4.,6.,8.,9.]),np.linspace(.1,1.,9),.1,.45),('negative_state',np.arange(9.),np.ones(9)*-.8,.15,.7)]:
    n=5; y=solve_ivp(lambda x,u:-decay*u+a*np.tanh(np.interp(x,t,c)),(t[0],t[-1]),[1.],t_eval=t,rtol=1e-11,atol=1e-12).y[0]
    w,p,b,scale,ok=run(t,c,y,n,decay)
    ybad=y.copy();ybad[n:]+=1000
    wb,pb,bb,sb,okb=run(t,c,ybad,n,decay)
    cb=c.copy();cb[n:]+=2
    wc,pc,_,_,okc=run(t,cb,y,n,decay)
    wr,pr,_,_,okr=run(t,c,y,n,decay,.1)
    rm=lambda x:float(np.sqrt(np.mean((x[n:]-y[n:])**2)))
    for label,cond in [('optimizer',ok and okb and okc and okr),('parameter recovery',abs(w-a)<2e-5),('trajectory recovery',np.max(abs(p-y))<2e-5),('heldout response invariance',w==wb and np.array_equal(p,pb) and scale==sb),('heldout covariate fit invariance',w==wc and np.array_equal(p[:n],pc[:n])),('covariate forecast changes',np.max(abs(p[n:]-pc[n:]))>1e-3),('initial condition',p[0]==y[0] and b[0]==y[0]),('baseline comparison',rm(p)<rm(b)),('regularization shrinks coefficient',abs(wr)<abs(w))]: check(name+': '+label,cond)
    metrics.append((name,w,rm(p),rm(b),wr,int(np.sum(p<0))))
for name,header,rows in [('10C_checks.csv',['check','status'],checks),('10C_metrics.csv',['scenario','estimated_weight','holdout_rmse','mechanistic_rmse','regularized_weight','negative_states'],metrics)]:
    with (out/name).open('w',newline='') as f: writer=csv.writer(f);writer.writerow(header);writer.writerows(rows)
print(metrics);print(f'{sum(x[1]=="PASS" for x in checks)}/{len(checks)} checks');assert all(x[1]=='PASS' for x in checks)
