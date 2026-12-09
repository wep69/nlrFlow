#!/usr/bin/env python3
"""Independent generator identities and paired nonlinear refits; not R execution."""
import csv, sys
from pathlib import Path
import numpy as np
from scipy.optimize import least_squares, minimize_scalar
out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(60601); checks=[]; attempts=[]; summary=[]
def check(name, value, target, tol=1e-10):
    error=abs(value-target)/max(1,abs(target));checks.append((name,value,target,error,tol,'PASS' if error<=tol else 'FAIL'))
def write(name, cols, rows):
    with (out/name).open('w',newline='') as f:
        w=csv.writer(f); w.writerow(cols); w.writerows(rows)
def fit(x,y,w):
    return least_squares(lambda p:np.sqrt(w)*(p[0]*x/(p[1]+x)-y),[9,2],bounds=([.01,.0001],[100,100]),ftol=1e-12,xtol=1e-12,gtol=1e-12,max_nfev=400)
for weighted in (False,True):
    tag='weighted' if weighted else 'unweighted'; n=40;x=np.linspace(.2,20,n);w=np.linspace(.5,3,n) if weighted else np.ones(n)
    y=10*x/(3+x)+rng.normal(0,.18/np.sqrt(w)); parent=fit(x,y,w); assert parent.success
    b=parent.x; mu=b[0]*x/(b[1]+x); e=y-mu;z=np.sqrt(w)*e; sigma=np.sqrt(z@z/(n-2));centered=(z-z.mean())*np.sqrt(n/(n-2))
    check(tag+' centered standardized mean',centered.mean(),0)
    check(tag+' centered standardized variance',np.mean(centered**2),np.sum((z-z.mean())**2)/(n-2))
    check(tag+' scale',sigma**2,np.sum(w*e**2)/(n-2))
    check(tag+' weight rescaling sigma',np.sqrt(np.sum(7*w*e**2)/(n-2))/np.sqrt(7),sigma)
    check(tag+' weight rescaling residual',np.max(np.abs((np.sqrt(7*w)*e-np.mean(np.sqrt(7*w)*e))*np.sqrt(n/(n-2))/np.sqrt(7*w)-centered/np.sqrt(w))),0)
    for i in [0,n//2,n-1]:
        check(f'{tag} residual support mean row {i}',np.mean(centered/np.sqrt(w[i])),0)
        check(f'{tag} residual support variance row {i}',np.var(centered/np.sqrt(w[i])),np.sum((z-z.mean())**2)/((n-2)*w[i]))
        check(f'{tag} parametric variance row {i}',(sigma/np.sqrt(w[i]))**2,sigma**2/w[i])
    for method in ['case','residual','parametric']:
        rowsout=[]
        for rep in range(1,201):
            idx=rng.integers(n,size=n) if method=='case' else np.arange(n)
            yy=y[idx] if method=='case' else mu+(centered[rng.integers(n,size=n)] if method=='residual' else rng.normal(0,sigma,n))/np.sqrt(w)
            xx=x[idx];ww=w[idx]
            try:
                r=fit(xx,yy,ww);rss=np.sum(r.fun**2)
                def prof(k):
                    basis=xx/(k+xx);a=np.sum(ww*basis*yy)/np.sum(ww*basis*basis);a=np.clip(a,.01,100);return np.sum(ww*(yy-a*basis)**2)
                v=minimize_scalar(prof,bounds=(.0001,100),method='bounded',options={'xatol':1e-11})
                delta=abs(rss-v.fun)/max(1,abs(v.fun));rank=np.linalg.matrix_rank(r.jac)
                accepted=bool(r.success and v.success and rank==2 and delta<1e-7 and not np.any(r.active_mask)); reason='' if accepted else 'convergence/rank/boundary/reference discrepancy'
                row=(tag,method,rep,accepted,reason,len(np.unique(idx)),*r.x,rss,v.fun,delta,rank)
            except Exception as exc:row=(tag,method,rep,False,str(exc),len(np.unique(idx)),*[float('nan')]*5,0)
            rowsout.append(row);attempts.append(row)
        valid=[r for r in rowsout if r[3]]; arr=np.array([[r[6],r[7]] for r in valid]);
        summary.append((tag,method,200,len(valid),200-len(valid),*np.std(arr,axis=0,ddof=1),max(r[10] for r in valid)))
write('06A_reference_checks.csv',['check','value','reference','scaled_error','tolerance','status'],checks)
write('06A_reference_attempts.csv',['scenario','method','replicate','accepted','reason','unique_rows','Vmax','Km','rss','profile_rss','scaled_difference','rank'],attempts)
write('06A_reference_summary.csv',['scenario','method','attempted','accepted','failed','sd_Vmax','sd_Km','max_scaled_rss_difference'],summary)
assert all(r[-1]=='PASS' for r in checks)
print(len(checks),'algebraic references;',len(attempts),'paired independent fits;',sum(r[3] for r in attempts),'accepted')
