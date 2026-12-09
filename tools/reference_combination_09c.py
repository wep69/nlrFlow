"""Independent SciPy references, not execution of R or its projected-gradient solver."""
from pathlib import Path
import csv
import numpy as np
from scipy.optimize import minimize, least_squares
from scipy.special import softmax
out=Path(__file__).resolve().parents[1]/'inst/metadata/validation_09C';out.mkdir(exist_ok=True)
checks=[]; summaries=[]; refits=[]
def check(name, ok): checks.append((name,'PASS' if bool(ok) else 'FAIL'))
def stack(y,p,u,equal):
    m=p.shape[1]; e=p-y[:,None]; a=np.ones(len(y)) if not equal else np.array([1/np.sum(u==i) for i in u]);a/=a.sum()
    scale=max(1e-100,np.max(np.abs(e)));z=e/scale*np.sqrt(a[:,None]);obj=lambda w: np.sum((z@w)**2);grad=lambda w: 2*z.T@(z@w)
    r=minimize(obj,np.full(m,1/m),jac=grad,bounds=[(0,1)]*m,constraints=[{'type':'eq','fun':lambda w:w.sum()-1,'jac':lambda w:np.ones(m)}],method='SLSQP',options={'ftol':1e-14,'maxiter':1000});w=r.x
    gap=grad(w)@w-min(grad(w));return r,w,gap,obj(w),np.sqrt(np.sum(a*(y-p@w)**2))
cases=[('row_balanced',np.array([0.,0,0,1]),np.tile([0.,1],(4,1)),np.array([1,1,1,2]),False,[.75,.25]),('unit_balanced',np.array([0.,0,0,1]),np.tile([0.,1],(4,1)),np.array([1,1,1,2]),True,[.5,.5]),('boundary',np.ones(4),np.tile([0.,1],(4,1)),np.arange(4),False,[0,1]),('three_interior',np.array([.2,.3,.5]),np.eye(3),np.arange(3),False,[.2,.3,.5]),('identical',np.arange(4.),np.tile(np.arange(4.)[:,None],(1,2)),np.arange(4),False,[.5,.5])]
for n,y,p,u,eq,expected in cases:
    r,w,gap,obj,rmse=stack(y,p,u,eq);check(n+' optimizer',r.success);check(n+' simplex',min(w)>=-1e-9 and abs(w.sum()-1)<1e-9);check(n+' analytic weights',np.allclose(w,expected,atol=1e-7));check(n+' duality gap',gap<1e-7);check(n+' no worse than vertices',rmse<=min(stack_rmse for stack_rmse in [np.sqrt(np.average((y-p[:,j])**2,weights=None if not eq else [1/np.sum(u==i) for i in u])) for j in range(p.shape[1])])+1e-8);summaries.append([n,'unit' if eq else 'row',*(list(w)+[np.nan]*(3-len(w))),rmse,gap])
# AIC formula includes estimated residual variance; compare likelihood independently.
x=np.arange(1.,31.);y=10*x/(4+x)+.1*np.sin(x)
funcs=[lambda b,t:b[0]*t/(b[1]+t),lambda b,t:b[0]*t/(b[1]+t)+b[2]];starts=[[9,3],[9,3,.1]]
ics=[];pp=np.zeros((18,2));testidx=np.arange(12,30)
for j,(f,b0) in enumerate(zip(funcs,starts)):
    r=least_squares(lambda b:f(b,x)-y,b0,ftol=1e-13,gtol=1e-13,xtol=1e-13);check(f'model{j} full convergence',r.success);rss=np.sum(r.fun**2);n=len(y);p=len(b0)+1;ll=-n/2*(np.log(2*np.pi*rss/n)+1);aic=-2*ll+2*p; aicc=aic+2*p*(p+1)/(n-p-1);bic=-2*ll+p*np.log(n);ics.append([aic,aicc,bic]);check(f'model{j} AICc correction',aicc>aic);check(f'model{j} BIC penalty',bic>aic)
    for i,te in enumerate(np.array_split(testidx,3)):
        tr=np.arange(te[0]);rr=least_squares(lambda b:f(b,x[tr])-y[tr],b0,ftol=1e-13,gtol=1e-13,xtol=1e-13);check(f'model{j} fold{i} convergence',rr.success);check(f'model{j} fold{i} strict chronology',max(tr)<min(te));pp[te-12,j]=f(rr.x,x[te])
    refits.append([j+1,aic,aicc,bic,*(list(r.x)+[np.nan]*(3-len(r.x)))])
w=softmax(-.5*np.array(ics)[:,1]);check('AICc normalized',np.isclose(w.sum(),1));check('AICc shift invariant',np.allclose(w,softmax(-.5*(np.array(ics)[:,1]+10000))));check('AICc lower IC larger weight',np.argmin(np.array(ics)[:,1])==np.argmax(w));r,sw,gap,obj,rmse=stack(y[testidx],pp,testidx,False);check('future optimizer',r.success);check('future duality gap',gap<1e-7);check('future simplex',np.isclose(sw.sum(),1) and min(sw)>=-1e-9);summaries.append(['nonlinear_future','row',*sw,np.nan,rmse,gap])
# Independent fixed-weight mixture moments by direct enumeration of two-point components.
for n,mu,var,w in [('distinct',[1,3],[4,1],[.25,.75]),('same',[2,2],[1,5],[.5,.5]),('single',[7,100],[2,10],[1,0])]:
    mu,var,w=map(np.asarray,(mu,var,w));mean=mu@w;between=((mu-mean)**2)@w;within=var@w;values=np.column_stack([mu-np.sqrt(var),mu+np.sqrt(var)]).ravel();mass=np.repeat(w/2,2);check(n+' mixture mean',np.isclose(values@mass,mean));check(n+' mixture variance',np.isclose(((values-mean)**2)@mass,between+within));check(n+' nonnegative',between>=0 and within>=0)
def write(name,header,rows):
    with (out/name).open('w',newline='') as f: cw=csv.writer(f);cw.writerow(header);cw.writerows(rows)
write('09C_reference_checks.csv',['check','status'],checks);write('09C_stacking.csv',['scenario','unit_weighting','w1','w2','w3','rmse','scaled_gap'],summaries);write('09C_refits.csv',['candidate','AIC','AICc','BIC','a','b','c0'],refits);write('09C_weights.csv',['method','w1','w2'],[['AICc',*softmax(-.5*np.array(ics)[:,1])],['stacking',*sw]])
print(f'{sum(x[1]=="PASS" for x in checks)}/{len(checks)} reference checks');print(*summaries,sep='\n');print('AICc weights',softmax(-.5*np.array(ics)[:,1]));assert all(x[1]=='PASS' for x in checks)
