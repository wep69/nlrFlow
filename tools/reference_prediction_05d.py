#!/usr/bin/env python3
"""Independent tangent-linear references, not execution of nlrFlow."""
import csv,sys
from pathlib import Path
import numpy as np
from scipy.optimize import least_squares
from scipy.stats import t,f
from scipy.integrate import quad
import statsmodels.api as sm
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
rows=[];examples=[]
def check(case,label,a,b,tol=1e-8):
 a=np.asarray(a);b=np.asarray(b);err=float(np.max(np.abs(a-b)/np.maximum(1,np.abs(b))));rows.append(dict(case=case,check=label,scaled_error=err,tolerance=tol,status='PASS' if np.isfinite(err) and err<=tol else 'FAIL'))
x=np.linspace(1,20,80);new=np.linspace(2,18,9);groups=np.repeat(np.arange(20),4)
fun=lambda b,x:b[0]*x/(b[1]+x)
jac=lambda b,x:np.column_stack((x/(b[1]+x),-b[0]*x/(b[1]+x)**2))
for name,w in [('unweighted',np.ones(80)),('weighted',np.linspace(.5,2,80))]:
 y=fun([10,3],x)+.08*np.sin(2*x)+.03*np.cos(np.arange(80)/4)
 b=least_squares(lambda b:np.sqrt(w)*(fun(b,x)-y),[9,2],jac=lambda b:np.sqrt(w)[:,None]*jac(b,x)).x
 J=jac(b,x);D=jac(b,new);r=y-fun(b,x);n,p=J.shape;df=n-p
 lm=sm.WLS(r,J,weights=w).fit();A=np.linalg.pinv(J*np.sqrt(w)[:,None]);z=r*np.sqrt(w);h=np.sum((J*np.sqrt(w)[:,None])*A.T,axis=1);sig2=z@z/df
 for typ in ['model','HC0','HC1','HC2','HC3','CR0','CR1']:
  if typ=='model':V=sig2*A@A.T;oracle=lm.cov_params();dof=df
  elif typ.startswith('HC'):
   s={'HC0':z,'HC1':z*np.sqrt(n/df),'HC2':z/np.sqrt(1-h),'HC3':z/(1-h)}[typ];V=(A*s)@(A*s).T;oracle=lm.get_robustcov_results(cov_type=typ).cov_params();dof=df
  else:
   S=np.stack([(A*z)[:,groups==i].sum(axis=1) for i in np.unique(groups)]);V=S.T@S*(20/19*(n-1)/df if typ=='CR1' else 1);oracle=lm.get_robustcov_results(cov_type='cluster',groups=groups,use_correction=typ=='CR1').cov_params();dof=19
  se=np.sqrt(np.einsum('ij,jk,ik->i',D,V,D));ref=np.sqrt(np.diag(D@oracle@D.T));check(name,typ+' mean SE',se,ref)
  center=fun(b,new);point=t.ppf(.975,dof);bonf=t.ppf(1-.05/(2*len(new)),dof)
  check(name,typ+' pointwise lower',center-point*se,center-point*ref)
  check(name,typ+' Bonferroni upper',center+bonf*se,center+bonf*ref)
  lo=np.exp(np.log(center)-point*se/center);hi=np.exp(np.log(center)+point*se/center);check(name,typ+' log geometric midpoint',np.sqrt(lo*hi),center)
  if typ=='model':
   sch=np.sqrt(p*f.ppf(.95,p,df));check(name,'Scheffe width',2*sch*se,2*sch*ref)
   future=sig2/np.linspace(.5,2,9);predse=np.sqrt(se**2+future);check(name,'future variance',predse**2-se**2,future)
   # Independent WLS tangent model oracle for new-observation variance.
   check(name,'Statsmodels future SE',predse,lm.get_prediction(D,weights=np.linspace(.5,2,9)).se_obs)
  elif typ.startswith('HC'):
   future=np.linspace(.1,.2,9);check(name,typ+' explicit future variance',np.sqrt(se**2+future)**2-se**2,future)
  for i,xx in enumerate(new):examples.append(dict(case=name,covariance=typ,x=xx,mean=center[i],se=se[i],lower=center[i]-point*se[i],upper=center[i]+point*se[i]))
 # smooth AUC gradient via quadrature vs closed form
 lo,hi=1,20;B=b[1];a=b[0];g=np.array([hi-lo-B*np.log((B+hi)/(B+lo)), -a*(np.log((B+hi)/(B+lo))+B/(B+hi)-B/(B+lo))]);g2=np.array([quad(lambda u:jac(b,np.array([u]))[0,i],lo,hi)[0] for i in range(2)]);check(name,'AUC gradient',g,g2)
for frac in [.1,.25,.5,.75,.9]:
 # Emax ED fraction, gradient in EC50
 ec=3.;q=frac/(1-frac);h=1e-5;check('Emax',f'ED{int(frac*100)} gradient',q,((ec+h)*q-(ec-h)*q)/(2*h))
for file,data in [('05D_reference_checks.csv',rows),('05D_prediction_examples.csv',examples)]:
 with (out/file).open('w',newline='') as h:wr=csv.DictWriter(h,fieldnames=data[0]);wr.writeheader();wr.writerows(data)
print(f'{sum(z["status"]=="PASS" for z in rows)}/{len(rows)} independent checks; max scaled error {max(z["scaled_error"] for z in rows):.3g}');assert all(z['status']=='PASS' for z in rows)
