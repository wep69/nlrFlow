"""Independent analytical/SciPy reference; does NOT execute R or Julia."""
from pathlib import Path
import csv
import numpy as np
from scipy.integrate import solve_ivp
from scipy.optimize import least_squares
P=Path(__file__).resolve().parents[1]/'inst/metadata/validation_10B'; P.mkdir(exist_ok=True)
checks=[]; metrics=[]; refs=[]
def ck(name,ok):
    checks.append((name,'PASS' if ok else 'FAIL')); assert ok,name
T=np.array([0,.2,1,2,4,8,12,20.]); step=1e-4
# physical rates are exp(log rate), sensitivity wrt log coordinates
# each function returns f, state Jacobian, parameter Jacobian

def decay(t,y,p):
    k=np.exp(p[0]); return -k*y,np.array([[-k]]),(-k*y).reshape(1,1)
def decay_exact(t,p):
    k=np.exp(p[0]); y=100*np.exp(-k*t); return y[:,None],(-k*t*y)[:,None,None]
def logistic(t,y,p):
    r,K=np.exp(p); x=y[0]; f=r*x*(1-x/K); return np.array([f]),np.array([[r*(1-2*x/K)]]),np.array([[f,r*x*x/K]])
def logistic_exact(t,p):
    r,K=np.exp(p); E=np.exp(-r*t); den=1+(K-1)*E; y=K/den
    return y[:,None],np.stack([K*(K-1)*E*r*t/den**2,K*(1-E)/den**2],axis=1)[:,None,:]
def pools(t,y,p):
    k=np.exp(p[0]); f=k*y[0]; return np.array([-f,f]),np.array([[-k,0],[k,0]]),np.array([[-f],[f]])
def pools_exact(t,p):
    y,s=decay_exact(t,p); return np.concatenate([y,100-y],axis=1),np.concatenate([s,-s],axis=1)
def recovery(t,y,p):
    k,A=np.exp(p); f=k*(A-y[0]); return np.array([f]),np.array([[-k]]),np.array([[f,k*A]])
def recovery_exact(t,p):
    k,A=np.exp(p); E=np.exp(-k*t); y=A+(5-A)*E
    return y[:,None],np.stack([(A-5)*k*t*E,A*(1-E)],axis=1)[:,None,:]
def confounded(t,y,p):
    k=np.exp(p.sum()); f=-k*y[0]; return np.array([f]),np.array([[-k]]),np.array([[f,f]])
def conf_exact(t,p):
    y,s=decay_exact(t,np.array([p.sum()])); return y,np.repeat(s,2,axis=2)

def solve(t,y,p,fun,aug=False,numerical=False):
    n,q=len(y),len(p)
    def rhs(t,z):
        x=z[:n]; f,A,B=fun(t,x,p)
        if not aug: return f
        if numerical:
            def jac(fn,v):
                out=[]
                for j in range(len(v)):
                    h=step*max(1,abs(v[j])); a=v.copy(); b=v.copy(); a[j]+=h;b[j]-=h
                    out.append((fn(a)-fn(b))/(a[j]-b[j]))
                return np.stack(out,axis=1)
            A=jac(lambda x:fun(t,x,p)[0],x); B=jac(lambda v:fun(t,x,v)[0],p)
        return np.r_[f,(A@z[n:].reshape(n,q)+B).ravel()]
    z=solve_ivp(rhs,(t[0],t[-1]),np.r_[y,np.zeros(n*q)] if aug else y,t_eval=t,method='LSODA',rtol=1e-10,atol=1e-10)
    if not z.success: raise RuntimeError(z.message)
    return (z.y[:n].T,z.y[n:].T.reshape(len(t),n,q)) if aug else z.y.T
for name,y,p,fun,exact in [('decay',[100],np.log([.1]),decay,decay_exact),('logistic',[1],np.log([.3,20]),logistic,logistic_exact),('pools',[100,0],np.log([.2]),pools,pools_exact),('recovery',[5],np.log([.3,30]),recovery,recovery_exact),('confounded',[100],np.log([.2,.5]),confounded,conf_exact)]:
    y=np.array(y,dtype=float); u,s=exact(T,p); a,b=solve(T,y,p,fun,True); c,d=solve(T,y,p,fun,True,True)
    fd=[]
    for j in range(len(p)):
        h=step*max(1,abs(p[j])); pp=p.copy(); pm=p.copy();pp[j]+=h;pm[j]-=h
        fd.append((solve(T,y,pp,fun)-solve(T,y,pm,fun))/(2*h))
    fd=np.stack(fd,axis=2)
    ck(name+' state',np.allclose(a,u,rtol=1e-7,atol=1e-7));ck(name+' sensitivity initial',np.all(b[0]==0));ck(name+' analytic rhs sensitivity',np.allclose(b,s,rtol=1e-6,atol=1e-6));ck(name+' central rhs sensitivity',np.allclose(d,s,rtol=2e-6,atol=2e-6));ck(name+' trajectory differences',np.allclose(fd,s,rtol=2e-5,atol=2e-5));ck(name+' central rhs trajectory',np.allclose(c,u,rtol=1e-7,atol=1e-7))
    for i,ti in enumerate(T):
        for j in range(len(y)):
            for k in range(len(p)):refs.append((name,ti,j+1,k+1,u[i,j],s[i,j,k]))
    sd=np.linspace(.5,1.5,u.size).reshape(u.shape); W=s.reshape(-1,len(p))/sd.ravel()[:,None]; sv=np.linalg.svd(W/np.linalg.norm(W,axis=0),compute_uv=False); rank=int(np.sum(sv>max(W.shape)*np.sqrt(np.finfo(float).eps)*sv[0]));ck(name+' expected rank',rank==(1 if name=='confounded' else len(p)))
    metrics.append((name,float(np.max(abs(b-s))),float(np.max(abs(d-s))),float(np.max(abs(fd-s))),rank))
    if name=='pools':ck('pools conservation sensitivity',np.allclose(b.sum(axis=1),0,atol=1e-8))
    if name=='confounded':continue
    obs=u+0.15*sd*np.sin(np.arange(u.size)).reshape(u.shape)
    def res(x):return ((solve(T,y,x,fun)-obs)/sd).ravel()
    def jac(x):return solve(T,y,x,fun,True)[1].reshape(-1,len(p))/sd.ravel()[:,None]
    def exres(x):return ((exact(T,x)[0]-obs)/sd).ravel()
    def exjac(x):return exact(T,x)[1].reshape(-1,len(p))/sd.ravel()[:,None]
    opt=least_squares(res,p+.1,jac=jac,gtol=1e-10,ftol=1e-11,xtol=1e-11); gold=least_squares(exres,p+.1,jac=exjac,gtol=1e-10,ftol=1e-11,xtol=1e-11)
    ck(name+' fit success',opt.success and gold.success);ck(name+' fitted parameters',np.allclose(opt.x,gold.x,atol=2e-6,rtol=2e-6));ck(name+' objective',np.isclose(np.sum(opt.fun**2),np.sum(gold.fun**2),atol=1e-8));ck(name+' local covariance',np.allclose(np.linalg.inv(opt.jac.T@opt.jac),np.linalg.inv(gold.jac.T@gold.jac),rtol=1e-5,atol=1e-8));ck(name+' recovery',np.max(abs(opt.x-p))<.05)
for fname,head,rows in [('10B_checks.csv',['check','status'],checks),('10B_metrics.csv',['scenario','max_forward_error','max_central_rhs_error','max_trajectory_fd_error','rank'],metrics),('10B_exact.csv',['scenario','time','state_index','parameter_index','state','sensitivity'],refs)]:
    with (P/fname).open('w',newline='') as f:w=csv.writer(f);w.writerow(head);w.writerows(rows)
print(f'{len(checks)} independent checks; {len(metrics)} scenarios; {len(refs)} state-sensitivity references; four fitted scenario pairs')
