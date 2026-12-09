#!/usr/bin/env python3
"""04C static gates and independent arithmetic; does not execute R."""
from pathlib import Path
import csv,json,re,sys
import numpy as np
from scipy.special import expit
from scipy.optimize import least_squares
p=Path(__file__).resolve().parents[1]; rows=json.loads((p/'inst/metadata/models_04B/04B_model_contracts.json').read_text()); reg={r['model']:r for r in rows}
s=(p/'R/start-search.R').read_text(); f=(p/'R/fit.R').read_text(); rd=(p/'man/nl_start.Rd').read_text(); tests=(p/'tests/testthat/test-start-search-04c.R').read_text()
# Parse the literal allowlist from the new R source; independent computation below.
lin={m:re.findall(r'"([A-Za-z0-9_]+)"',val) for m,val in re.findall(r'(\w+)=(c\([^)]*\)|"[^"]+")',s.split('.nl_start_candidates')[0])}
checks={'version':bool(re.search(r'^Version: (?:0\.4\.0\.900[34]|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$',(p/'DESCRIPTION').read_text(),re.M)), '24 heuristic families':all(re.search(r'^    '+m+r'\s*=',f,re.M) for m in reg), '17 separable families':len(lin)==17 and all(set(v)<=set(reg[m]['parameters']) for m,v in lin.items()),'public search options':all(x in f and x in rd for x in ('strategy','control','diagnostics','varpro')),'default heuristic': 'strategy=c("heuristic"' in f, 'no new exports':len(re.findall(r'^export\(',(p/'NAMESPACE').read_text(),re.M))==90,'transform in optimization':'.nl_open_transform(stats::setNames(z,nonlinear)' in s,'rank check and weighted QR':all(t in s for t in ('Q$rank!=length(linear)','qr.coef','D*sqrt(w)')),'row-aligned weights and complete inputs':all(t in s for t in ('rownames(data)','finite complete numeric data','Weight scaling underflow')),'scientific checks':'.nl_check_model_parameters(model,par,x)' in s,'finite penalty not selectable':'!is.null(e$par)' in s and 'scaled_objective=best$value' in s,'attempt log and structured error':all(t in s for t in ('invalid_evaluations','convergence_code','nlr_start_search_error','selected_stage')),'local random stream':'.nl_with_seed(ctl$seed' in s,'grid cap':'grid_limit-1L' in s,'ten prepared tests':tests.count('test_that(')==10,'existing nls engine unchanged':'nls=list(formula=formula,data=data,start=start' in f}
func={'exp':np.exp,'log':np.log,'sqrt':np.sqrt,'abs':np.abs,'pmax':np.maximum,'pmin':np.minimum,'ifelse':np.where,'expm1':np.expm1,'log1p':np.log1p,'plogis':expit}
def ev(model,x,par):
 with np.errstate(all='ignore'):
  return eval(reg[model]['canonical_rhs'].replace('^','**').replace('stats::',''),{'__builtins__':{}},{**func,'x':np.asarray(x,float),**par})
def profile(model,x,y,w,par,linear):
 q=dict(par);q.update({k:0. for k in linear});off=ev(model,x,q);cols=[]
 for k in linear:
  u=dict(q);u[k]=1.;cols.append(ev(model,x,u)-off)
 D=np.column_stack(cols);A=D*np.sqrt(w)[:,None];sc=np.max(np.abs(A),axis=0)
 if np.any(sc<=0):raise ValueError('zero column')
 v,_,rank,_=np.linalg.lstsq(A/sc,(y-off)*np.sqrt(w),rcond=1e-10)
 if rank!=len(linear):raise ValueError('rank deficient')
 q.update(dict(zip(linear,v/sc)));return q,D,off
out=[]
def rec(m,check,a,b,atol=1e-9,rtol=1e-9):
 a=np.asarray(a);b=np.asarray(b);err=float(np.max(np.abs(a-b)));ok=bool(np.all(np.isfinite(a)) and np.all(np.isfinite(b)) and np.allclose(a,b,atol=atol,rtol=rtol));out.append(dict(model=m,check=check,max_absolute_error=err,atol=atol,rtol=rtol,status='PASS' if ok else 'FAIL',scope='Independent Python; R NOT RUN'))
for m,linear in lin.items():
 r=reg[m];q=dict(zip(r['parameters'],r['anchor']));x=np.asarray(r['grid']);w=np.linspace(.2,1,len(x));y=ev(m,x,q)
 b,D,off=profile(m,x,y,w,q,linear)
 rec(m,'weighted affine coefficient recovery',[b[k] for k in linear],[q[k] for k in linear])
 q2={**q,**{k:1.3*q[k] for k in linear}};rec(m,'affine basis reconstruction',off+D@np.array([q2[k] for k in linear]),ev(m,x,q2))
# Noisy exact same weighted objective: profile versus joint least squares, not R timing/convergence.
rng=np.random.default_rng(20261206); bench=[]
for m in ['michaelis_menten','exponential_decay','gaussian_peak']:
 r=reg[m]; names=r['parameters'];q=dict(zip(names,r['anchor']));linear=lin[m];non=[k for k in names if k not in linear];x=np.linspace(min(r['grid']),max(r['grid']),80);w=np.linspace(.25,1,len(x));y=ev(m,x,q)+rng.normal(0,.03,len(x))
 def residual(q):return (ev(m,x,q)-y)*np.sqrt(w)
 def pr(z):
  q2={**q,**dict(zip(non,z))};b,_,_=profile(m,x,y,w,q2,linear);return residual(b)
 fit=least_squares(pr,[q[k]*1.1 for k in non],xtol=1e-13,gtol=1e-13,ftol=1e-13)
 b,_,_=profile(m,x,y,w,{**q,**dict(zip(non,fit.x))},linear)
 full=least_squares(lambda t:residual(dict(zip(names,t))),[q[k]*1.1 for k in names],xtol=1e-13,gtol=1e-13,ftol=1e-13)
 a=float(np.sum(residual(b)**2));c=float(np.sum(full.fun**2));rec(m,'profile versus joint weighted RSS',a,c,1e-10,1e-8);rec(m,'profile versus joint coefficients',[b[k] for k in names],full.x,1e-6,1e-6)
 bench.append(dict(model=m,n=len(x),profile_RSS=a,joint_RSS=c,profile_nonlinear_dimension=len(non),joint_dimension=len(names),profile_success=fit.success,joint_success=full.success,scope='SciPy independent implementation; not nlrFlow benchmark'))
 assert fit.success and full.success
# Boundary and scale checks on the mathematical search design.
rec('transform','lower bound roundtrip',2+np.exp(np.log(3)),5)
rec('transform','upper bound roundtrip',8-np.exp(np.log(3)),5)
rec('transform','bilateral roundtrip',2+6*expit(np.log(3)-np.log(3)),5)
# Weighted scaling preserves the objective ranking (exact up to a common factor).
q=dict(Vmax=10,Km=2);x=np.linspace(0,20,40);y=ev('michaelis_menten',x,q)+.1;w=np.linspace(1,5,40);r=y-ev('michaelis_menten',x,q);ys=np.max(abs(y))
rec('objective','scaled weighted RSS identity',np.mean(w/max(w)*(r/ys)**2),np.sum(w*r*r)/(len(x)*max(w)*ys**2))
# Rank failure at constant predictors, a deliberately nonidentifiable linear subproblem.
try:profile('exponential_decay',np.ones(8),np.ones(8),np.ones(8),dict(plateau=2,amplitude=8,k=.2),lin['exponential_decay']);rank_reject=False
except ValueError:rank_reject=True
rec('profile','rank-deficient basis rejected',int(rank_reject),1)
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
for r in out:print(r['status'],r['model'],r['check'],r['max_absolute_error'])
if len(sys.argv)>1:
 target=Path(sys.argv[1]);target.mkdir(parents=True,exist_ok=True)
 for name,items in [('04C_reference_checks.csv',out),('04C_profile_comparison.csv',bench)]:
  with (target/name).open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(items[0]));w.writeheader();w.writerows(items)
print(f'{sum(checks.values())}/{len(checks)} static gates; {sum(r["status"]=="PASS" for r in out)}/{len(out)} independent references. R NOT RUN.')
assert all(checks.values()) and all(r['status']=='PASS' for r in out)
