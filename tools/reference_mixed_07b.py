"""Independent Gaussian mixed-model references, not R/NLME/SAEM execution."""
import sys
from pathlib import Path
import numpy as np
import pandas as pd
from scipy.special import roots_hermitenorm, expit
from scipy.integrate import quad
from scipy.optimize import minimize
from scipy.linalg import cholesky, solve_triangular
from scipy.stats import norm
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(20261207)
checks=[];examples=[];attempts=[];fixtures=[]
def ck(case,metric,got,expected,tol=1e-8):
    got=np.asarray(got);expected=np.asarray(expected);error=float(np.max(np.abs(got-expected)/np.maximum(1,np.abs(expected))))
    checks.append(dict(case=case,metric=metric,scaled_error=error,tolerance=tol,status='PASS' if error<=tol else 'FAIL'))
def rule(n,q):
    A=np.diag(np.sqrt(np.arange(1,n)),1);v,U=np.linalg.eigh(A+A.T);w=U[0]**2
    idx=np.indices((n,)*q).reshape(q,-1).T
    return v[idx],np.prod(w[idx],axis=1)
for n in (3,7,11,13,23):
    z,w=rule(n,1);a,b=roots_hermitenorm(n)
    ck(f'GH{n}','nodes',z[:,0],a);ck(f'GH{n}','weights',w,b/np.sqrt(2*np.pi));ck(f'GH{n}','normalization',w.sum(),1)
    ck(f'GH{n}','first two moments',np.array([w@z[:,0],w@(z[:,0]**2)]),[0,1]);ck(f'GH{n}','fourth moment',w@(z[:,0]**4),3)
for q in (1,2,3):
    D=np.full((q,q),.035);np.fill_diagonal(D,.16);beta=np.linspace(.3,.7,q);u=np.linspace(.4,1.0,q)
    z,w=rule(13,q);E=z@np.linalg.cholesky(D).T
    ck(f'CORR{q}','random covariance',E.T@(E*w[:,None]),D)
    h=np.exp((E+beta)@u);mean=w@h;sd=np.sqrt(w@(h-mean)**2);m=np.exp(beta@u+u@D@u/2);s=m*np.sqrt(np.expm1(u@D@u))
    ck(f'CORR{q}','exponential mean',mean,m);ck(f'CORR{q}','exponential sd',sd,s)
    examples.append(dict(scenario=f'correlated_exponential_{q}d',zero=np.exp(beta@u),marginal=mean,between_group_sd=sd,reference_mean=m,reference_sd=s))
for x in (.5,2,5,10):
    h=x/(3+x);z,w=rule(13,1);y=(8+.7*z[:,0])*h;m=w@y;s=np.sqrt(w@(y-m)**2)
    ck(f'MM{x}','additive marginal mean',m,8*h);ck(f'MM{x}','additive group sd',s,.7*h)
    y=np.exp(np.log(8)+.35*z[:,0])*h;m=w@y;s=np.sqrt(w@(y-m)**2);exact=8*h*np.exp(.35**2/2)
    ck(f'MM{x}','log-amplitude mean',m,exact);ck(f'MM{x}','log-amplitude sd',s,exact*np.sqrt(np.expm1(.35**2)))
    examples.append(dict(scenario=f'log_amplitude_MM_x{x}',zero=8*h,marginal=m,between_group_sd=s,reference_mean=exact,reference_sd=exact*np.sqrt(np.expm1(.35**2))))
    y=10*expit(.5*(x-4)-.45*z[:,0]);m=w@y;s=np.sqrt(w@(y-m)**2)
    qm=quad(lambda t:10*expit(.5*(x-4)-.45*t)*norm.pdf(t),-12,12,epsabs=1e-12)[0]
    qs=quad(lambda t:(10*expit(.5*(x-4)-.45*t)-qm)**2*norm.pdf(t),-12,12,epsabs=1e-12)[0]**.5
    ck(f'LOGISTIC{x}','integrated mean',m,qm);ck(f'LOGISTIC{x}','integrated sd',s,qs)
    examples.append(dict(scenario=f'logistic_location_x{x}',zero=10*expit(.5*(x-4)),marginal=m,between_group_sd=s,reference_mean=qm,reference_sd=qs))
# Exact marginal Gaussian likelihood: MM with random additive amplitude.
for scenario in ('balanced','unbalanced'):
  for rep in range(20):
    groups=[]
    for g in range(18):
      n=8 if scenario=='balanced' else 5+g%6
      x=np.linspace(.5,12,n);u=rng.normal(0,.8);y=(8+u)*x/(3+x)+rng.normal(0,.25,n);groups.append((x,y))
      if rep==0: fixtures.extend(dict(scenario=scenario,group=g+1,x=xx,y=yy) for xx,yy in zip(x,y))
    def objective(logpar,dense=False):
      V,K,tau,sigma=np.exp(logpar);total=0.
      for x,y in groups:
        h=x/(K+x);r=y-V*h
        if dense:
          L=cholesky(sigma**2*np.eye(len(x))+tau**2*np.outer(h,h),lower=True)
          z=solve_triangular(L,r,lower=True);total+=len(x)*np.log(2*np.pi)+2*np.log(np.diag(L)).sum()+z@z
        else:
          ss=h@h;d=1+tau**2/sigma**2*ss
          total+=len(x)*np.log(2*np.pi*sigma**2)+np.log(d)+(r@r)/sigma**2-(tau**2/sigma**4)*(h@r)**2/d
      return total/2
    bounds=np.log([[2,20],[.1,20],[.01,4],[.03,2]])
    a=minimize(objective,np.log([7.,2.,.6,.3]),method='L-BFGS-B',bounds=bounds,options={'ftol':1e-13,'gtol':1e-6,'maxiter':300})
    p=np.exp(a.x);V,K,tau,sigma=p
    ck(f'{scenario}_{rep}','dense vs rank-one nll',objective(a.x),objective(a.x,True),1e-10)
    b=minimize(lambda z:objective(z,True),np.log([7.,2.,.6,.3]),method='L-BFGS-B',bounds=bounds,options={'ftol':1e-13,'gtol':1e-6,'maxiter':300})
    ck(f'{scenario}_{rep}','independent optimum nll',objective(a.x),objective(b.x,True),1e-8)
    ck(f'{scenario}_{rep}','independent optimum parameters',p,np.exp(b.x),2e-4)
    us=[];ds=[]
    for x,y in groups:
      h=x/(K+x);r=y-V*h;C=sigma**2*np.eye(len(x))+tau**2*np.outer(h,h)
      us.append(tau**2*(h@r)/(sigma**2+tau**2*(h@h)));ds.append(tau**2*h@np.linalg.solve(C,r))
    ck(f'{scenario}_{rep}','conditional modes',us,ds,1e-10)
    attempts.append(dict(scenario=scenario,replicate=rep+1,n=sum(len(x) for x,y in groups),groups=len(groups),Vmax=V,Km=K,tau=tau,sigma=sigma,nll=objective(a.x),rank_one_success=bool(a.success),dense_success=bool(b.success),boundary=bool(np.any(np.isclose(a.x,bounds[:,0],atol=1e-5)|np.isclose(a.x,bounds[:,1],atol=1e-5)))))
pd.DataFrame(checks).to_csv(out/'07B_reference_checks.csv',index=False)
pd.DataFrame(examples).to_csv(out/'07B_prediction_examples.csv',index=False)
pd.DataFrame(attempts).to_csv(out/'07B_ml_attempts.csv',index=False)
pd.DataFrame(fixtures).to_csv(out/'07B_reference_data.csv',index=False)
print(pd.DataFrame(attempts).groupby('scenario')[['Vmax','Km','tau','sigma','rank_one_success','dense_success','boundary']].mean().to_string())
print('checks',len(checks),'pass',sum(x['status']=='PASS' for x in checks),'max_scaled_error',max(x['scaled_error'] for x in checks))
assert all(x['status']=='PASS' for x in checks)
