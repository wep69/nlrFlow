#!/usr/bin/env python3
"""Independent mathematical teaching references; not execution of nlrFlow in R."""
import csv, math, itertools, sys
from pathlib import Path
import numpy as np
from scipy.optimize import minimize_scalar, least_squares
from scipy.integrate import dblquad
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12F'
out.mkdir(parents=True,exist_ok=True); rows=[]; values=[]
def ck(v,name,got,want,tol=1e-8):
    got,want=float(got),float(want); rows.append([v,name,got,want,tol,'PASS' if np.isclose(got,want,atol=tol,rtol=tol) else 'FAIL'])
def val(v,name,x):values.append([v,name,float(x)])
def pred(x,p):return p[0]*(-np.expm1(-p[1]*x))
for name,x in [('short',np.linspace(.01,.1,20)),('wide',np.linspace(.1,30,20)),('single',np.ones(20))]:
    p=np.array([8.,.3]); J=np.column_stack((-np.expm1(-p[1]*x),p[0]*x*np.exp(-p[1]*x)))
    for j in range(2):
        e=np.eye(2)[j]*1e-6; ck('v13',name+' gradient '+str(j),np.max(np.abs(J[:,j]-(pred(x,p+e)-pred(x,p-e))/2e-6)),0,2e-7)
    d=np.linalg.svd(J/np.linalg.norm(J,axis=0),compute_uv=False); rank=int(sum(d>d[0]*1e-8)); ck('v13',name+' rank',rank,1 if name=='single' else 2);val('v13',name+' condition',d[0]/d[-1] if rank==2 else np.inf)
ck('v13','structural invariance',np.max(np.abs(2*3*np.arange(10)-(2*5)*(3/5)*np.arange(10))),0)
e=np.array([1,1,1,5]);g=np.array([1,1,1,2]);ck('v16','row RMSE',np.sqrt(np.mean(e**2)),np.sqrt(7));ck('v16','group RMSE',np.sqrt(np.mean([np.mean(e[g==i]**2) for i in [1,2]])),np.sqrt(13))
y=np.array([0,0,0,1]);
for name,weight,expected in [('row',np.ones(4),.25),('unit',np.array([1/3,1/3,1/3,1]),.5)]:
    opt=minimize_scalar(lambda w:np.average((y-w)**2,weights=weight),bounds=(0,1),method='bounded');ck('v16',name+' weight',opt.x,expected,1e-6)
M=np.array([[4,4],[2,10],[-5,15]]);ck('v16','expected action',np.argmax(M.mean(1)),1);ck('v16','lower half action',np.argmax(M.min(1)),0);ck('v16','AICc correction',2*4*5/(20-4-1),8/3);ck('v16','coverage Monte Carlo SE',math.sqrt(.9*.1/1000),.009486832980505138)
def q(s,a):
    m=len(s);r=math.ceil((m+1)*(1-a));return np.sort(s)[r-1] if r<=m else np.inf
for m,a,ans in [(18,.05,np.inf),(19,.05,19),(9,.1,9),(8,.1,np.inf)]:ck('v22',f'quantile {m} {a}',q(np.arange(1,m+1),a),ans)
ck('v22','ties',q(np.repeat(2.,19),.05),2);ck('v22','row coverage',np.mean([1,1,1,0]),.75);ck('v22','group coverage',np.mean([1,0]),.5)
for x,y,b,sx,sy in [(2,5,2,.5,1),(3,4,1.5,1,.7),(-1,2,0.2,.2,2)]:
    z=(x/sx**2+b*y/sy**2)/(1/sx**2+b*b/sy**2);Q=lambda v:(x-v)**2/sx**2+(y-b*v)**2/sy**2
    opt=minimize_scalar(Q,bounds=(-10,10),method='bounded');ck('v22',f'EIV coordinate {x}',opt.x,z,1e-6)
mean=dblquad(lambda v,u:u*v,0,1,lambda u:0,lambda u:1)[0];v=dblquad(lambda v,u:(u*v-mean)**2,0,1,lambda u:0,lambda u:1)[0];ck('v23','product mean',mean,.25);ck('v23','product variance',v,7/144);ck('v23','first order',1/48/v,3/7);ck('v23','total effect',1/36/v,4/7);ck('v23','interaction',1-2*(1/48/v),1/7);ck('v23','additive first input',1/(1+4),.2)
x=np.array([.2,1,3,6,12,25]);J=np.column_stack((-np.expm1(-.3*x),8*x*np.exp(-.3*x))); I0=np.eye(2)*.01; ds=[]
for i,j in itertools.combinations(range(len(x)),2):
    I=I0+J[[i,j]].T@J[[i,j]]; ld=np.linalg.slogdet(I)[1]; ck('v23',f'determinant {i},{j}',np.exp(ld),I[0,0]*I[1,1]-I[0,1]**2); ds.append((ld,i,j))
ld,i,j=max(ds);val('v23','optimal dose 1',x[i]);val('v23','optimal dose 2',x[j]);val('v23','optimal log determinant',ld)
x=np.linspace(.1,20,80);y=8*x/(3+x);tr=x<=8;te=~tr
for deg in [1,2]:
    coef=np.polynomial.polynomial.polyfit(x[tr],y[tr],deg);rmse=np.sqrt(np.mean((np.polynomial.polynomial.polyval(x[te],coef)-y[te])**2));val('v28',f'degree {deg} held RMSE',rmse);ck('v28',f'degree {deg} held error nonzero',rmse>0,1)
fit=least_squares(lambda p:p[0]*x[tr]/(p[1]+x[tr])-y[tr],[7,2]);ck('v28','rational convergence',fit.success,1);ck('v28','rational coefficients',np.max(np.abs(fit.x-[8,3])),0,1e-6);rmse=np.sqrt(np.mean((fit.x[0]*x[te]/(fit.x[1]+x[te])-y[te])**2));ck('v28','rational held error',rmse,0,1e-6);val('v28','rational held RMSE',rmse)
C=np.array([3,5,8]);L=np.array([1,.7,.8]);nd=[i for i in range(3) if not any(C[j]<=C[i] and L[j]<=L[i] and (C[j]<C[i] or L[j]<L[i]) for j in range(3))];ck('v28','Pareto count',len(nd),2);ck('v28','dominated candidate',2 in nd,0)
x=np.arange(0,201,10);P=np.column_stack((2+6*(1-np.exp(-.025*x)),2+6*x/(40+x)));w=np.array([.5,.5]);mu=P@w;D=((P-mu[:,None])**2)@w;ck('v29','pairwise identity',np.max(abs(D-.25*(P[:,0]-P[:,1])**2)),0);eligible=(x>=10)&(x<=120);choice=x[np.argmax(np.where(eligible,D,-np.inf))];val('v29','selected feasible dose',choice);ck('v29','feasibility',10<=choice<=120,1)
for w in [np.array([.5,.5]),np.array([.9,.1])]:
    p=np.array([5,9]);ck('v29',f'weighted spread {w[0]}',w@((p-w@p)**2),16*np.prod(w))
ck('v29','spacing 25',np.min(abs(np.array([20,60])-25))>=10,0);ck('v29','spacing 30',np.min(abs(np.array([20,60])-30))>=10,1)
for fn,header,content in [('reference_checks.csv',['vignette','check','value','expected','tolerance','status'],rows),('reference_values.csv',['vignette','quantity','value'],values)]:
    with (out/fn).open('w',newline='') as f:wr=csv.writer(f);wr.writerow(header);wr.writerows(content)
print(f'{sum(r[-1]=="PASS" for r in rows)}/{len(rows)} checks; native R NOT RUN');assert all(r[-1]=='PASS' for r in rows)
