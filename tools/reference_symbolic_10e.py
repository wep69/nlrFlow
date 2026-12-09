"""Independent fixed-library reference, not evolutionary PySR/Julia execution."""
from pathlib import Path
import csv
import numpy as np
from scipy.integrate import solve_ivp
p=Path(__file__).resolve().parents[1]/'inst/metadata/validation_10E'
checks=[];metrics=[]
def check(case,test,ok):
    checks.append((case,test,'PASS' if ok else 'FAIL'));assert ok,(case,test)
# Fixed candidate libraries; fit constants only on a temporal prefix.
for case,truth,bases in [
    ('growth',lambda x: .4*x-.03*x*x,[lambda x: np.ones((len(x),1)),lambda x: x[:,None],lambda x: np.c_[x,x*x]]),
    ('nutrient',lambda x: 1.5*np.exp(-.2*x),[lambda x: np.ones((len(x),1)),lambda x: np.c_[np.ones(len(x)),x],lambda x: np.exp(-.2*x)[:,None]]),
    ('forcing',lambda x: .8*np.sin(x)+.2*x,[lambda x: np.ones((len(x),1)),lambda x: x[:,None],lambda x: np.c_[np.sin(x),x]])]:
    x=np.linspace(.1,8,40);y=truth(x);n=25
    fit=lambda response,b: np.linalg.lstsq(b(x[:n]),response[:n],rcond=None)[0]
    scores=[]
    for i,b in enumerate(bases,1):
        a=fit(y,b); altered=y.copy();altered[n:]+=100
        check(case,f'candidate_{i}_holdout_invariance',np.array_equal(a,fit(altered,b)))
        err=b(x[n:])@a-y[n:];rmse=np.sqrt(np.mean(err**2));mae=np.mean(abs(err));scores.append(rmse)
        check(case,f'candidate_{i}_metric_order',rmse+1e-12>=mae)
        metrics.append((case,i,rmse,mae,len(err),'evaluated'))
    check(case,'known_candidate_recovered',scores[-1]<1e-12)
    check(case,'simpler_candidates_not_exact',min(scores[:-1])>1e-4)
# Domain failure: do not hide invalid rows with nanmean.
with np.errstate(invalid='ignore',divide='ignore'):
    for label,z in [('log',np.log(np.array([-1.,0.,2.]))),('sqrt',np.sqrt(np.array([-1.,0.,2.]))),('division',1/np.array([0.,1.,2.]))]:
        nvalid=int(np.isfinite(z).sum());check('domain',label+'_rejected',nvalid<len(z));metrics.append(('domain_'+label,1,'','',nvalid,'failed'))
# Recovered RHS integration: fixed candidate reference only.
t=np.linspace(0,5,51);a=.4;b=.03;u0=1.
sol=solve_ivp(lambda t,u:a*u-b*u*u,(0,5),[u0],t_eval=t,rtol=1e-10,atol=1e-12)
exact=(a/b)/(1+((a/b)/u0-1)*np.exp(-a*t))
check('trajectory','solver_success',sol.success);check('trajectory','analytic_agreement',np.max(np.abs(sol.y[0]-exact))<1e-8)
for name,header,rows in [('10E_checks.csv',['case','test','status'],checks),('10E_metrics.csv',['case','candidate_id','validation_rmse','validation_mae','n_valid','status'],metrics)]:
    with (p/name).open('w',newline='') as f: w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(len(checks),'independent checks passed');print('\n'.join(map(str,metrics)))
