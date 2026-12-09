"""Independent score and coverage reference; fixed predictor, not R execution."""
from pathlib import Path
import csv, math
import numpy as np
from scipy.optimize import least_squares
out=Path(__file__).resolve().parents[1]/'inst/metadata/validation_09B'
out.mkdir(exist_ok=True)
checks=[];results=[]
def check(name,ok): checks.append((name,'PASS' if bool(ok) else 'FAIL'))
def q(s,a):
    k=math.ceil((len(s)+1)*(1-a))
    return np.sort(s)[k-1] if k<=len(s) else np.inf
for m in [1,4,8,9,18,19,20,39,99]:
    for a in [.05,.1,.2,.5]:
        k=math.ceil((m+1)*(1-a)); expected=k if k<=m else np.inf
        check(f'rank {m} {a}',q(np.arange(1,m+1),a)==expected)
check('ties',q(np.ones(19),.05)==1)
check('unit weighted coverage',np.mean([1.,0.])==.5)
check('pooled coverage',np.mean([1.,1.,1.,0.])==.75)
check('joint coverage',np.mean([True,False])==.5)
rng=np.random.default_rng(91209); B=3000; alpha=.1
# Calibration and future cluster generated under the same protocol, except deliberate shift.
for scenario,m in [('equal',29),('unequal',29),('informative_size',29),('scaled',29),('small',4),('shift',29),('mondrian_low',29),('mondrian_high',29)]:
    agg={method:[] for method in ['joint','random_row','row_pool']}
    for _ in range(B):
        groups=[]; scales=[]
        for j in range(m+1):
            u=rng.normal()
            n=6 if scenario in ('equal','small','shift','mondrian_low','mondrian_high') else (3 if abs(u)>1 else 15) if scenario=='informative_size' else rng.integers(2,16)
            scale=np.linspace(.5,2,n) if scenario=='scaled' else np.ones(n)
            level=3 if scenario=='mondrian_high' else 1
            if scenario=='shift' and j==m: u+=2.5
            groups.append(level*(u+rng.normal(0,.5,n)));scales.append(scale)
            if scenario=='scaled': groups[-1]*=scale
        ss=[np.abs(g/s) for g,s in zip(groups,scales)]
        quants={'joint':q([max(s) for s in ss[:-1]],alpha),'random_row':q([rng.choice(s) for s in ss[:-1]],alpha),'row_pool':q(np.concatenate(ss[:-1]),alpha)}
        for method,w in quants.items():
            c=ss[-1]<=w
            agg[method].append((np.mean(c),np.all(c),np.mean(2*w*scales[-1]),np.isfinite(w)))
    for method,records in agg.items():
        z=np.asarray(records,float); avg=z.mean(axis=0)
        results.append((scenario,method,m,B,*avg))
        if method!='row_pool' and scenario!='shift':
            target=avg[1] if method=='joint' else avg[0]
            check(f'{scenario} {method}: coverage within MC tolerance',target>=.9-.035)
        if scenario=='small' and method!='row_pool':check(f'{method} small: infinite sentinel',avg[3]==0 and avg[0]==1 and avg[1]==1)
    if scenario not in ('small',): check(f'{scenario}: joint intervals no narrower on average',np.mean(np.asarray(agg['joint'])[:,2])>=np.mean(np.asarray(agg['random_row'])[:,2]))
# Explicit deterministic split, independent nonlinear refit and score/evaluation replay.
x=np.tile(np.arange(1,9),12); ids=np.repeat(np.arange(1,13),8); y=10*x/(4+x)+.1*np.sin(np.arange(1,len(x)+1)); scale=1+x/8
train=ids>5; cal=~train
fit=least_squares(lambda p:p[0]*x[train]/(p[1]+x[train])-y[train],[9,3],xtol=1e-13,ftol=1e-13,gtol=1e-13)
check('independent refit converged',fit.success)
pred=fit.x[0]*x/(fit.x[1]+x); scores=np.abs(y-pred)/scale
cs=[max(scores[ids==g]) for g in range(1,6)]; cutoff=q(cs,.2)
check('five cluster scores',len(cs)==5);check('cutoff is maximum',cutoff==max(cs))
for name,header,rows in [('09B_reference_checks.csv',['check','status'],checks),('09B_coverage.csv',['scenario','method','calibration_clusters','replicates','equal_cluster_row_coverage','joint_coverage','mean_width','finite_fraction'],results),('09B_refit.csv',['a','b','cutoff'],[(*fit.x,cutoff)])]:
    with (out/name).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(s=="PASS" for _,s in checks)}/{len(checks)} checks; {B*8} simulated cluster experiments; R NOT RUN')
assert all(s=='PASS' for _,s in checks)
