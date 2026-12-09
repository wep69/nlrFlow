"""Independent split/point-prediction references. Does not execute R."""
from pathlib import Path
import csv
import numpy as np
from scipy.optimize import least_squares

out=Path(__file__).resolve().parents[1]/'inst/metadata/validation_09A'; out.mkdir(exist_ok=True)
checks=[]; summaries=[]; splits=[]
def check(name, ok):
    checks.append((name,'PASS' if bool(ok) else 'FAIL'))
def metrics(e,unit):
    e=np.asarray(e); unit=np.asarray(unit)
    groups=[e[unit==i] for i in np.unique(unit)]
    return np.array([np.sqrt(np.mean(e**2)),np.mean(abs(e)),np.mean(e),np.sqrt(np.mean([np.mean(g**2) for g in groups])),np.mean([np.mean(abs(g)) for g in groups]),np.mean([np.mean(g) for g in groups])])
def forward(t,k,initial,gap):
    times=np.unique(t); blocks=np.array_split(times[initial:],k); out=[]
    for b in blocks:
        j=np.searchsorted(times,b[0]); train=times[:j-gap]; exclude=times[j-gap:j]
        out.append((np.flatnonzero(np.isin(t,train)),np.flatnonzero(np.isin(t,b)),np.flatnonzero(np.isin(t,exclude))))
    return out
for label,t,k,initial,gap in [('regular',np.arange(1,31),3,12,0),('ties_irregular',np.repeat([1,2,5,9,12,15,21,34,55],2)[::-1],2,4,1),('unequal_blocks',np.arange(1,22),4,6,2),('unequal_replicates',np.repeat(np.arange(1,15),np.arange(1,15)%3+1),3,5,1)]:
    u=np.unique(t); plans=forward(t,k,initial,gap)
    seen=np.concatenate([te for _,te,_ in plans]); check(label+': expected test rows',np.array_equal(np.sort(seen),np.flatnonzero(np.isin(t,u[initial:])))); check(label+': no repeated test rows',len(np.unique(seen))==len(seen))
    for j,(tr,te,ga) in enumerate(plans,1):
        check(f'{label}:{j}: strict past',max(t[tr])<min(t[te])); check(f'{label}:{j}: gap',len(np.unique(t[ga]))==gap);check(f'{label}:{j}: disjoint',not (set(tr)&set(te) or set(ga)&set(tr) or set(ga)&set(te)))
        check(f'{label}:{j}: whole times', all(np.all(np.isin(np.flatnonzero(t==v),te)) for v in np.unique(t[te])))
        splits.append((label,j,len(tr),len(te),len(ga),float(max(t[tr])),float(min(t[te]))))
    # Fit an independently specified nonlinear curve, with deterministic disturbances.
    x=t.astype(float); y=10*x/(4+x)+.1*np.sin(np.arange(1,len(t)+1))
    pred=np.full(len(t),np.nan)
    for j,(tr,te,ga) in enumerate(plans,1):
        fit=least_squares(lambda p:p[0]*x[tr]/(p[1]+x[tr])-y[tr],[9,3],bounds=([0,0],[np.inf,np.inf]))
        check(f'{label}:{j}: fit success',fit.success and np.isfinite(fit.x).all()); pred[te]=fit.x[0]*x[te]/(fit.x[1]+x[te])
    check(label+': initial unscored',np.isnan(pred[np.isin(t,u[:initial])]).all());check(label+': complete test',np.isfinite(pred[seen]).all())
    m=metrics(y[seen]-pred[seen],t[seen]); summaries.append((label,len(t),len(seen),*m))
# Hand-computable weighted risk and signed residual cases.
for label,e,g,expected in [('unequal_group',[1,1,1,5],[1,1,1,2],[np.sqrt(7),2,2,np.sqrt(13),3,3]),('signed',[1,-1,3,-3],[1,1,2,2],[np.sqrt(5),2,0,np.sqrt(5),2,0]),('zero',[0,0],[1,2],[0]*6)]:
    m=metrics(e,g)
    for i,(a,b) in enumerate(zip(m,expected)):check(f'{label}:metric {i+1}',np.isclose(a,b,rtol=1e-12,atol=1e-12))
    summaries.append((label,len(e),len(e),*m))
# Separate fixed whole-group assignment control; folds can have unequal row counts.
group=np.repeat(np.arange(1,7),[2,3,5,7,9,11]); fold=np.array([1,2,3,1,2,3])[group-1]
for k in [1,2,3]:
    train=group[fold!=k];test=group[fold==k];check(f'group {k}: no shared units',not np.intersect1d(train,test).size);check(f'group {k}: held out complete',all(np.all(fold[group==g]==k) for g in np.unique(test)))
for file,header,rows in [('09A_reference_checks.csv',['check','status'],checks),('09A_reference_metrics.csv',['scenario','n_total','n_scored','RMSE','MAE','Bias','unit_RMSE','unit_MAE','unit_Bias'],summaries),('09A_reference_splits.csv',['scenario','fold','n_train','n_test','n_gap','last_training_time','first_test_time'],splits)]:
    with (out/file).open('w',newline='') as f: w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(s=="PASS" for _,s in checks)}/{len(checks)} checks; {len(summaries)} scenarios; {len(splits)} nonlinear fits; R NOT RUN')
assert all(s=='PASS' for _,s in checks)
