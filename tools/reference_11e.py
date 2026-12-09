"""Independent sampled-grid reference, not execution of nlrFlow/R/Julia."""
import csv
from pathlib import Path
import numpy as np
from scipy.integrate import trapezoid
P=Path(__file__).resolve().parents[1]/'inst/metadata/validation_11E'
checks=[]; fixtures=[]; summaries=[]
def check(case,metric,actual,expected):
    ok=bool(np.isclose(actual,expected,rtol=1e-12,atol=1e-12,equal_nan=True))
    checks.append(dict(case=case,metric=metric,actual=actual,expected=expected,status='PASS' if ok else 'FAIL'))
# Known analytic integrals of constant/affine sampled magnitudes (no sign change except zero).
cases=[('aligned', [0,1,4],[2]*3,[1]*3,[8,4,12,8,4,12,1/3,0]),
       ('opposed',[0,1,4],[2]*3,[-1]*3,[8,-4,4,8,4,4,1/3,2/3]),
       ('cancelled',[0,1,4],[2]*3,[-2]*3,[8,-8,0,8,8,0,.5,1]),
       ('zero',[0,1,4],[0]*3,[0]*3,[0,0,0,0,0,0,np.nan,np.nan]),
       ('irregular',[0,1,4],[1,1,1],[0,1,4],[4,8,12,4,8,12,2/3,0]),
       ('single',[5],[2],[-1],[np.nan]*8)]
keys=['known_integral','neural_integral','total_integral','abs_known_integral','abs_neural_integral','abs_total_integral','neural_fraction','cancellation_fraction']
for case,t,k,n,expected in cases:
    t,k,n=map(lambda x:np.asarray(x,dtype=float),(t,k,n)); total=k+n
    for a,b,c in zip(t,k,n): fixtures.append(dict(case=case,time=a,known=b,neural=c,total=b+c))
    if len(t)==1: actual=[np.nan]*8
    else:
        actual=[trapezoid(v,t) for v in (k,n,total,abs(k),abs(n),abs(total))]
        mag=actual[3]+actual[4]
        actual += [actual[4]/mag,1-actual[5]/mag] if mag else [np.nan,np.nan]
    summaries.append(dict(case=case,**dict(zip(keys,actual))))
    for metric,a,e in zip(keys,actual,expected):check(case,metric,a,e)
# Partition boundary is not included: [0,1] and [4,5] vs full [0,5].
check('partition','training_integral',trapezoid([2,2],[0,1]),2)
check('partition','holdout_integral',trapezoid([2,2],[4,5]),2)
check('partition','omitted_boundary_integral',trapezoid([2]*4,[0,1,4,5])-4,6)
# Identical trajectory can hide completely different decomposition.
check('seed','prediction_RMS',np.sqrt(np.mean((np.array([1,2,3])-np.array([1,2,3]))**2)),0)
check('seed','neural_RMS',np.sqrt(np.mean((np.array([0,1,2])-np.array([1,2,3]))**2)),1)
# Comparison with mechanistic baseline on retained points.
check('baseline','hybrid_RMSE',np.sqrt(np.mean(np.array([1,-1])**2)),1)
check('baseline','mechanistic_RMSE',np.sqrt(np.mean(np.array([2,-2])**2)),2)
check('baseline','RMSE_gain',2-1,1)
# Depth-separated errors, not pooled over space.
check('depth','depth_10_RMSE',np.sqrt(np.mean(np.array([.01,0,-.01])**2)),np.sqrt(2/3)*.01)
check('depth','depth_30_RMSE',np.sqrt(np.mean(np.array([.04,.03,.02])**2)),np.sqrt(.0029/3))
# Unequal sample density changes pointwise fraction, not the linear sampled integral.
t=np.array([0,.1,.2,4]); n=t; k=np.ones(4)
check('density','time_fraction',trapezoid(n,t)/(trapezoid(n,t)+trapezoid(k,t)),2/3)
check('density','point_fraction',np.mean(n/(n+k)),(0+1/11+1/6+4/5)/4)
for fn,rs in [('11E_reference_checks.csv',checks),('11E_sampled_fixtures.csv',fixtures),('11E_contribution_reference.csv',summaries)]:
    with (P/fn).open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=rs[0]);w.writeheader();w.writerows(rs)
print(f'{sum(r["status"]=="PASS" for r in checks)}/{len(checks)} independent checks')
assert all(r['status']=='PASS' for r in checks)
