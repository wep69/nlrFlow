#!/usr/bin/env python3
"""04B static gates and independent Python arithmetic. Does not execute R."""
from pathlib import Path
import re,json,csv,sys,hashlib,tarfile
import numpy as np
from scipy.special import expit
p=Path(__file__).resolve().parents[1]; R=p/'R'; meta=p/'inst/metadata/models_04B'; rows=json.loads((meta/'04B_model_contracts.json').read_text()); reg=(R/'model-registry.R').read_text(); adm=(R/'model-admissibility.R').read_text(); num=(R/'model-numerics.R').read_text(); core=(R/'core.R').read_text(); tests=(p/'tests/testthat/test-model-numerics-04b.R').read_text()
actual={m.group(1):(m.group(2).replace('"','').split(','),m.group(3)) for m in re.finditer(r'^    (\w+) = list\(category="[^"]+", parameters=c\(([^)]*)\),\s*rhs="([^"]+)"',reg,re.M)}
prior=json.loads((p/'inst/metadata/models_04A/04A_model_contracts.json').read_text());old={r['model']:r for r in prior}; names=[r['model'] for r in rows]
checks={
'version': bool(re.search(r'^Version: (?:0\.4\.0\.900[234]|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$',(p/'DESCRIPTION').read_text(),re.M)),
'24 canonical identities':list(actual)==names and all(actual[r['model']]==(r['parameters'],r['canonical_rhs']) and r['parameters']==old[r['model']]['parameters'] for r in rows),
'24 point checks':all(re.search(r'^    '+m+r'=',adm,re.M) for m in names),
'24 metadata states':all(r['enforcement']=='registered_point_checks_04B' for r in rows),
'11 changed RHS':sum(r['canonical_rhs']!=old[r['model']]['canonical_rhs'] for r in rows)==11,
'no clamp on Weibull or log dose': 'pmax(x' not in actual['weibull_growth'][1] and 'pmax(x' not in actual['log_logistic4'][1],
'no discriminant floor': '1e-12' not in actual['nonrectangular_hyperbola'][1] and 'pmin' in actual['nonrectangular_hyperbola'][1],
'public bounds and gradient metadata':all(t in core for t in ['z$parameter_bounds <- .nl_model_bounds(model)','z$gradient_method']),
'coupled domain checks':all(t in adm for t in ['theta_s>theta_r','top>bottom','Asym>y0','x>=log(b)/k']),
'predict checks coupled support':'.nl_check_model_parameters(object$model,stats::coef(object$fit),x)' in (R/'methods.R').read_text(),
'point check simulation/refit':'.nl_check_model_parameters' in (R/'simulation.R').read_text() and '.nl_check_registered_fit(out)' in (R/'fit-specification.R').read_text(),
'analytic and finite difference paths':all(t in num for t in ['.nl_analytic_models <-','.nl_registered_jacobian <-','eval_at(bp)-eval_at(bm)','Nondifferentiable','Transformation overflow']),
'analytic use requires matching formula':all(t in (R/'bootstrap-diagnostics.R').read_text() for t in ['identical(object$formula[[3L]]','.nl_registered_jacobian','gradient_method=gradient_method','boundary=boundary']),
'10 prepared R scenarios':tests.count('test_that(')==10,
'public API count':len(re.findall(r'^export\(',(p/'NAMESPACE').read_text(),re.M))==90,
'prior 23 alternatives retained':sum(bool(r['alternative']) for r in rows)==23,
}
# Only package-owned arithmetic is translated, for independent reference evaluations.
func={'exp':np.exp,'log':np.log,'sqrt':np.sqrt,'abs':np.abs,'pmax':np.maximum,'pmin':np.minimum,'ifelse':np.where,'expm1':np.expm1,'log1p':np.log1p,'plogis':expit}
def ev(rhs,v):
 with np.errstate(all='ignore'):
  return eval(rhs.replace('^','**').replace('stats::',''),{'__builtins__':{}},{**func,**v})
results=[]
def rec(m,kind,a,b,atol=1e-10,rtol=1e-10):
 a=np.asarray(a);b=np.asarray(b);err=float(np.max(np.abs(a-b)));ok=bool(np.all(np.isfinite(a)) and np.all(np.isfinite(b)) and np.allclose(a,b,atol=atol,rtol=rtol));results.append(dict(model=m,check=kind,max_absolute_error=err,atol=atol,rtol=rtol,status='PASS' if ok else 'FAIL',scope='Independent Python arithmetic; R NOT RUN'))
for r in rows:
 m=r['model'];v=dict(zip(r['parameters'],r['anchor'])); x=np.array(r['grid'],float); rec(m,'nominal curve equivalence to 04A',ev(r['canonical_rhs'],{**v,'x':x}),ev(old[m]['canonical_rhs'],{**v,'x':x}))
def pred(m,x,**pnew):
 a=next(r for r in rows if r['model']==m);v=dict(zip(a['parameters'],a['anchor']));v.update(pnew);return ev(a['canonical_rhs'],{**v,'x':np.asarray(x,float)})
rec('nonrectangular_hyperbola','theta=0 rectangular limit',pred('nonrectangular_hyperbola',[0,1,20,1e100],theta=0),pred('rectangular_hyperbola',[0,1,20,1e100]))
rec('nonrectangular_hyperbola','theta=1 minimum limit',pred('nonrectangular_hyperbola',[0,1,20,1e100],theta=1),np.minimum(.5*np.array([0,1,20,1e100]),10)-1)
rec('nonrectangular_hyperbola','near-zero light retains nonzero gross assimilation',pred('nonrectangular_hyperbola',1e-12,Rd=0),5e-13,1e-25,1e-10)
rec('nonrectangular_hyperbola','scale equivariance without dimensional floor',pred('nonrectangular_hyperbola',[0,1,20],Amax=1e-12,alpha=5e-14,Rd=1e-13),pred('nonrectangular_hyperbola',[0,1,20])*1e-13,1e-25,1e-10)
rec('log_logistic4','zero descending',pred('log_logistic4',0),10)
rec('log_logistic4','zero increasing',pred('log_logistic4',0,slope=-1.7),2)
rec('log_logistic4','extreme positive support',pred('log_logistic4',[1e-200,1e200]),[10,2])
rec('weibull_growth','tiny time nonzero',pred('weibull_growth',1e-12),10*(1e-12/4)**1.5,1e-30,1e-10)
rec('richards','extreme signed support',pred('richards',[-1e5,1e5]),[0,10])
rec('hill','extreme dose',pred('hill',[0,1e200]),[2,10])
rec('van_genuchten','extreme suction',pred('van_genuchten',[0,1e200]),[.45,.08])
rec('michaelis_menten','extreme dose',pred('michaelis_menten',[0,1e300]),[0,10])
# Independently transcribed analytic derivatives compared to central difference of stable RHS.
def jac(m,x,v):
 with np.errstate(all='ignore'):
  if m=='logistic':
   A,t,s=[v[k] for k in ('Asym','xmid','scal')];z=(x-t)/s; L=expit(z);D=L*expit(-z);return np.column_stack([L,-A*D/s,-A*D*z/s])
  if m=='gompertz':
   A,k,t=[v[k] for k in ('Asym','k','xmid')];z=-k*(x-t);T=np.exp(z-np.exp(z));return np.column_stack([np.exp(-np.exp(z)),A*T*(x-t),-A*T*k])
  if m=='richards':
   A,t,s,n=[v[k] for k in ('Asym','xmid','scal','nu')];z=(t-x)/s;S=np.logaddexp(0,z);G=np.exp(-S/n);L=expit(z);return np.column_stack([G,-A*G*L/(n*s),A*G*L*z/(n*s),A*G*S/n**2])
  if m in ('hill','log_logistic4'):
   b,t,e,h=[v[k] for k in ('bottom','top','EC50','h' if m=='hill' else 'slope')];z=np.log(x)-np.log(e);sgn=1 if m=='hill' else -1;L=expit(sgn*h*z);D=L*expit(-sgn*h*z);H=np.where(x==0,0,D*z);return np.column_stack([1-L,L,-sgn*(t-b)*D*h/e,sgn*(t-b)*H])
  if m=='gaussian_peak':
   A,t,s=[v[k] for k in ('amplitude','mu','sigma')];z=(x-t)/s;G=np.exp(-z*z/2);return np.column_stack([np.ones_like(x),G,A*G*z/s,A*G*z*z/s])
  if m in ('michaelis_menten','emax','langmuir'):
   A,K=[v[k] for k in ('Vmax','Km') if m=='michaelis_menten'] if m=='michaelis_menten' else ([v['Emax'],v['EC50']] if m=='emax' else [v['qmax'],v['K']]); z=np.log(x)+(np.log(K) if m=='langmuir' else -np.log(K));L=expit(z);D=L*expit(-z);return np.column_stack(([np.ones_like(x)] if m=='emax' else [])+[L,(1 if m=='langmuir' else -1)*A*D/K])
  if m=='exponential_decay':
   G=np.exp(-v['k']*x);return np.column_stack([np.ones_like(x),G,-v['amplitude']*x*G])
analytic=['logistic','gompertz','richards','michaelis_menten','hill','gaussian_peak','emax','langmuir','log_logistic4','exponential_decay']
for m in analytic:
 r=next(r for r in rows if r['model']==m);v=dict(zip(r['parameters'],r['anchor'])); x=np.asarray(r['grid'],float);f=[]
 for k in r['parameters']:
  h=1e-6*max(abs(v[k]),1);f.append((ev(r['canonical_rhs'],{**v,k:v[k]+h,'x':x})-ev(r['canonical_rhs'],{**v,k:v[k]-h,'x':x}))/(2*h))
 rec(m,'analytic versus central differences',jac(m,x,v),np.column_stack(f),2e-7,2e-6)
rec('transformation','positive roundtrip',np.exp(np.log(2)),2)
rec('transformation','bounded roundtrip',expit(np.log(.25)-np.log(.75)),.25)
rec('transformation','upper bounded roundtrip',-np.exp(np.log(3)),-3)
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
for r in results:print(r['status'],r['model'],r['check'],r['max_absolute_error'])
if len(sys.argv)>1:
 with open(sys.argv[1],'w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(results[0]));w.writeheader();w.writerows(results)
print(f'{sum(checks.values())}/{len(checks)} static gates; {sum(r["status"]=="PASS" for r in results)}/{len(results)} independent numerical checks; R runtime NOT RUN.')
assert all(checks.values()) and all(r['status']=='PASS' for r in results)
