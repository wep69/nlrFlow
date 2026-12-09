from pathlib import Path
import csv,sys,json,time,warnings
import numpy as np
import scipy
from scipy.optimize import least_squares
from scipy.special import expit
from scipy.linalg import svd
root=Path(sys.argv[1]); out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
read=lambda n:list(csv.DictReader((root/n).open()))
cases=read('nist_cases.csv');data=read('nist_observations.csv');pars=read('nist_parameters.csv'); results=[]; checks=[]; details=[]
def calc(name,x,b):
 a,c=b[:2]
 with np.errstate(over='ignore',invalid='ignore',divide='ignore',under='ignore'):
  if name in ('Misra1a','BoxBOD'):
   e=np.exp(-c*x);u=-np.expm1(-c*x);return a*u,np.column_stack((u,a*x*e))
  if name=='Misra1d':
   z=1+c*x;return a*c*x/z,np.column_stack((c*x/z,a*x/z**2))
  if name in ('Rat42','Rat43'):
   d=b[2];z=c-d*x;L=np.logaddexp(0,z);h=expit(z);nu=b[3] if name=='Rat43' else 1;u=np.exp(-L/nu);y=a*u
   J=[u,-y*h/nu,y*h*x/nu]
   if name=='Rat43':J.append(y*L/nu**2)
   return y,np.column_stack(J)
  if name=='Eckerle4':
   z=(x-b[2])/c;u=np.exp(-.5*z*z)/c;y=a*u;return y,np.column_stack((u,y*(z*z-1)/c,y*z/c))
 raise ValueError(name)
def rel(a,b):return float(np.max(np.abs(np.asarray(a)-b)/np.maximum(np.abs(b),1e-300)))
for case in cases:
 n=case['case']; rows=[r for r in data if r['case']==n]; pp=[r for r in pars if r['case']==n];x=np.array([float(r['x']) for r in rows]);y=np.array([float(r['y']) for r in rows]);b=np.array([float(r['certified']) for r in pp]);se=np.array([float(r['certified_se']) for r in pp]);rss=float(case['rss']);df=int(case['df']);assert len(x)==int(case['n']) and len(b)==int(case['p']) and df==len(x)-len(b)
 def stats(b):
  yh,J=calc(n,x,b);r=yh-y;ss=float(r@r);U,s,V=svd(J,full_matrices=False);rank=int(np.sum(s>np.finfo(float).eps*max(J.shape)*s[0]));cov=(V.T*(1/s**2))@V*ss/df if rank==len(b) else np.full((len(b),len(b)),np.nan);return ss,np.sqrt(np.diag(cov)),rank
 ss,estse,rank=stats(b)
 for key,val,target,tol in [('rss',ss,rss,1e-8),('residual_sd',np.sqrt(ss/df),float(case['residual_sd']),1e-8),('se_max_relative',rel(estse,se),0,2e-6)]:
  error=abs(val-target)/(abs(target) if target else 1);checks.append(dict(case=n,check=key,observed=val,reference=target,error=error,tolerance=tol,status='PASS' if error<=tol else 'FAIL'))
 for method in ('lm','trf'):
  for start in ('start1','start2'):
   b0=np.array([float(r[start]) for r in pp]);t=time.perf_counter();rec=dict(case=n,method=method,start=start,success=False,certified_match=False,status='ERROR',message='',nfev='',rss='',rss_rel_error='',coef_max_rel_error='',se_max_rel_error='',jacobian_rank='',elapsed_s='')
   try:
    fit=least_squares(lambda z:calc(n,x,z)[0]-y,b0,jac=lambda z:calc(n,x,z)[1],method=method,x_scale='jac',max_nfev=5000,ftol=1e-13,xtol=1e-13,gtol=1e-13)
    ss,estse,rank=stats(fit.x);rerr=rel(ss,rss);cerr=rel(fit.x,b);serr=rel(estse,se)
    match=bool(fit.success and rank==len(b) and rerr<=1e-7 and cerr<=1e-4 and serr<=1e-4)
    rec.update(success=bool(fit.success),certified_match=match,status='MATCH' if match else 'MISMATCH',message=fit.message,nfev=fit.nfev,rss=ss,rss_rel_error=rerr,coef_max_rel_error=cerr,se_max_rel_error=serr,jacobian_rank=rank)
    for i,r in enumerate(pp):details.append(dict(case=n,method=method,start=start,parameter=r['parameter'],estimate=fit.x[i],certified=b[i],estimated_se=estse[i],certified_se=se[i]))
   except Exception as e:rec['message']=str(e)
   rec['elapsed_s']=time.perf_counter()-t;results.append(rec)
for name,rows in [('04E_certification_checks.csv',checks),('04E_scipy_attempts.csv',results),('04E_scipy_coefficients.csv',details)]:
 with (out/name).open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
print('SciPy',scipy.__version__,'NumPy',np.__version__,'certification consistency',sum(r['status']=='PASS' for r in checks),'/',len(checks),'matches',sum(r['certified_match'] for r in results),'/',len(results))
for r in results:print(r['case'],r['method'],r['start'],r['status'],r['coef_max_rel_error'],r['rss_rel_error'])
assert all(r['status']=='PASS' for r in checks)
