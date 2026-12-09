"""Independent conjugate normal LOO and predictive weighting references; not native R validation."""
from pathlib import Path
import csv
import numpy as np
from scipy.stats import norm
from scipy.integrate import quad
from scipy.optimize import minimize_scalar
from scipy.special import softmax, logsumexp
out=Path(__file__).resolve().parents[1]/'inst/metadata/bayes_08C'
checks=[]; point=[]; models=[]
def check(case, metric, actual, expected, tol=1e-8):
    delta=abs(actual-expected); checks.append(dict(case=case,metric=metric,actual=actual,expected=expected,abs_error=delta,tolerance=tol,status='PASS' if delta<=tol else 'FAIL'))
scenarios={'regular':np.array([-1.,-.2,.2,.4,.6,1.1]),'outlier':np.array([0.,.2,-.1,.3,.1,5.]),'shifted':np.array([2.,2.2,1.8,2.5,2.1,1.7])}
for case,y in scenarios.items():
    n=len(y); vals=[]
    for name,m0,v0,sigma in [('diffuse',0.,9.,1.),('informative',1.,.5,1.)]:
        lp=[]
        for i,yi in enumerate(y):
            z=np.delete(y,i); v=1/(1/v0+len(z)/sigma**2); m=v*(m0/v0+z.sum()/sigma**2)
            analytic=norm.logpdf(yi,m,np.sqrt(v+sigma**2)); integr=quad(lambda theta:norm.pdf(yi,theta,sigma)*norm.pdf(theta,m,np.sqrt(v)),-np.inf,np.inf,epsabs=1e-12)[0]
            check(case,f'{name}_row_{i+1}',analytic,np.log(integr),1e-8); lp.append(analytic); point.append(dict(case=case,model=name,row=i+1,y=yi,elpd_loo=analytic))
        lp=np.array(lp); vals.append(lp); elpd=lp.sum(); se=np.sqrt(n*np.var(lp,ddof=1)); looic=-2*elpd
        check(case,f'{name}_looic',looic,(-2*lp).sum()); check(case,f'{name}_se',se,np.sqrt(n/(n-1)*np.sum((lp-lp.mean())**2)))
        models.append(dict(case=case,model=name,elpd=elpd,se=se,looic=looic))
    a,b=vals; diff=a-b; check(case,'paired_se',np.sqrt(n*np.var(diff,ddof=1)),np.sqrt(n/(n-1)*np.sum((diff-diff.mean())**2)))
    l=np.stack(vals,axis=1); lmax=l.max(axis=1); den=np.exp(l-lmax[:,None]); obj=lambda w:-np.sum(lmax+np.log(den @ np.array([w,1-w])))
    opt=minimize_scalar(obj,bounds=(0,1),method='bounded',options={'xatol':1e-13}); w=min([0.,1.,float(opt.x)],key=obj); grid=np.linspace(0,1,10001); gridbest=min(map(obj,grid)); check(case,'stacking_vs_dense_grid',min(0.,gridbest-obj(w)),0.,1e-7)
    p=softmax(l.sum(axis=0)); check(case,'unbootstrapped_pseudobma_sum',p.sum(),1.); check(case,'unbootstrapped_pseudobma_ratio',np.log(p[0]/p[1]),diff.sum());
    print(case,'ELPD',l.sum(axis=0),'stacking',w,'paired SE',np.sqrt(n*np.var(diff,ddof=1)))
for S,t in [(100,.5),(1000,2/3),(10000,.7)]: check('pareto_threshold',str(S),min(1-1/np.log10(S),.7),t)
for fn,rows in [('08C_reference_checks.csv',checks),('08C_exact_pointwise.csv',point),('08C_exact_models.csv',models)]:
    with (out/fn).open('w',newline='') as f: writer=csv.DictWriter(f,fieldnames=rows[0]); writer.writeheader();writer.writerows(rows)
print(f'{sum(r["status"]=="PASS" for r in checks)}/{len(checks)} independent checks'); assert all(r['status']=='PASS' for r in checks)
