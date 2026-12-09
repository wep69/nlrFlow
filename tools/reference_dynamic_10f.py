"""Independent design and control reference; does not execute R or Julia."""
from pathlib import Path
import csv,itertools
import numpy as np
from scipy.integrate import quad, solve_ivp
from scipy.optimize import minimize_scalar
P=Path(__file__).resolve().parents[1]/'inst/metadata/validation_10F'; P.mkdir(exist_ok=True)
checks=[]; metrics=[]
def check(name,ok):
    checks.append((name,'PASS' if ok else 'FAIL')); assert ok,name
for name,t,sd in [('regular',np.arange(1.,9),np.ones(8)),('irregular',np.array([.2,.8,1.5,3,5,9]),np.ones(6)),('heteroscedastic',np.arange(1.,9),np.linspace(.5,2,8))]:
    a=np.column_stack((1-np.exp(-.4*t),2*t*np.exp(-.4*t)))/sd[:,None]; q=np.eye(2)*.1; m=q.copy(); chosen=[]; gains=[]
    for k in range(3):
        avail=[i for i in range(len(t)) if i not in chosen and all(abs(t[i]-t[j])>=1 for j in chosen)]
        g=[np.log1p(a[i]@np.linalg.solve(m,a[i])) for i in avail]
        direct=[np.linalg.slogdet(m+np.outer(a[i],a[i]))[1]-np.linalg.slogdet(m)[1] for i in avail]
        check(name+f': determinant lemma {k}',np.allclose(g,direct)); j=avail[np.argmax(g)];chosen.append(j);gains.append(max(g));m+=np.outer(a[j],a[j])
    ref=max(np.linalg.slogdet(q+a[list(ix)].T@a[list(ix)])[1] for ix in itertools.combinations(range(len(t)),3) if np.all(np.diff(t[list(ix)])>=1))
    check(name+': spacing',np.all(np.diff(np.sort(t[chosen]))>=1));check(name+': gain',np.isclose(sum(gains),np.linalg.slogdet(m)[1]-np.linalg.slogdet(q)[1]));check(name+': rank',np.linalg.matrix_rank(a[chosen])==2);check(name+': upper benchmark',np.linalg.slogdet(m)[1]<=ref+1e-10)
    metrics.append((name,'design',','.join(map(str,t[chosen])),np.linalg.slogdet(m)[1],ref))
for name,knots in [('exact start',[0,2,5]),('prestart',[-4,-2,2,5]),('single',[-3]),('irregular',[-1,1,1.7,4.9,5])]:
    t=np.array(knots,float); u=np.arange(len(t))*.1+.2; dur=np.maximum(0,np.minimum(np.r_[t[1:],5],5)-np.maximum(t,0)); active=dur>0
    f=lambda x:u[np.clip(np.searchsorted(t,x,side='right')-1,0,len(u)-1)]
    ref=quad(f,0,5,points=t[(t>0)&(t<5)],epsabs=1e-12)[0]
    check(name+': horizon',np.isclose(dur.sum(),5));check(name+': exposure',np.isclose(dur@u,ref));check(name+': inactive invariance',np.isclose(dur@np.where(active,u,999),ref))
    # dB/dt = control - k B: integrate piecewise exactly and with SciPy.
    b=1.; num=1.; k=.3
    for dt,rate in zip(dur[active],u[active]):
        b=b*np.exp(-k*dt)+rate/k*(1-np.exp(-k*dt)); sol=solve_ivp(lambda _,y:rate-k*y,[0,dt],[num],rtol=1e-11,atol=1e-12); num=sol.y[0,-1]
    check(name+': terminal',np.isclose(b,num,rtol=1e-9)); metrics.append((name,'control',';'.join(map(str,dur)),ref,b))
# Constant control, analytic concave terminal response: optimize bounded objective.
for cost in [.05,.3,1.]:
    fun=lambda u:-(1-np.exp(-5*u))+5*cost*u
    exact=np.clip(-np.log(cost)/5,0,1); opt=minimize_scalar(fun,bounds=(0,1),method='bounded',options={'xatol':1e-12}); val=min(fun(opt.x),fun(0),fun(1));check(f'optimum {cost}',np.isclose(val,fun(exact),atol=1e-9));metrics.append((str(cost),'bounded optimum',str(exact),fun(exact),val))
for name,header,data in [('10F_checks.csv',['check','status'],checks),('10F_metrics.csv',['scenario','type','selected_or_duration','value','reference'],metrics)]:
    with (P/name).open('w',newline='') as f: w=csv.writer(f);w.writerow(header);w.writerows(data)
print(f'{len(checks)}/{len(checks)} independent checks passed');print(*metrics,sep='\n')
