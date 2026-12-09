"""Independent reference, not R execution. Conditional on known Km=3."""
import csv, sys
from pathlib import Path
import numpy as np
from scipy.stats import norm
from scipy.optimize import least_squares
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/bootstrap_06B';out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(60702); M=300; B=399
raw=[];checks=[]
def save(name,rows):
    with (out/name).open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def check(name,ok):checks.append(dict(check=name,status='PASS' if ok else 'FAIL'))
# Exact enumeration of two unequal clusters, multiplicities and row-weighted estimand.
x=np.array([1.,2.,4.,8.,10.]);y=np.array([3.,4.,6.,8.,9.]);w=np.array([1.,2.,1.,3.,2.]);g=[np.array([0,1]),np.array([2,3,4])];h=x/(3+x)
for a in range(2):
    for b in range(2):
        rows=np.r_[g[a],g[b]]; coef=np.sum(w[rows]*h[rows]*y[rows])/np.sum(w[rows]*h[rows]**2)
        ref=least_squares(lambda p:np.sqrt(w[rows])*(y[rows]-h[rows]*p[0]),[10.]).x[0]
        check(f'weighted enumeration {a}{b}',abs(coef-ref)<1e-7)
        check(f'whole unequal cluster {a}{b}',len(rows)==len(g[a])+len(g[b]))
# Fixed design x, random top/child effects proportional to h; correct conditional mean.
for scenario in ['unequal_clusters','stratified_clusters','nested_random_stages']:
    G=16; sizes=np.resize([3,4,6,8],G) if scenario=='unequal_clusters' else np.full(G,6)
    group=np.repeat(np.arange(G),sizes); n=len(group); x=np.tile([1.,3.,6.,10.,15.,20.],int(np.ceil(n/6)))[:n];h=x/(3+x)
    strata=np.repeat([0,1],G//2); leaf=np.concatenate([np.repeat(np.arange(3),2) for _ in range(G)]) if scenario=='nested_random_stages' else None
    units=[np.flatnonzero(group==j) for j in range(G)]; h2=h*h
    for r in range(M):
        effects=rng.normal(0,1,G)
        if scenario=='stratified_clusters': effects+=np.where(strata==0,-1.5,1.5)
        y=h*(10+effects[group])+rng.normal(0,.4,n)
        if leaf is not None:y+=h*rng.normal(0,.65,(G,3))[group,leaf]
        num=h*y; den=h2; point=num.sum()/den.sum()
        sN=np.array([num[u].sum() for u in units]);sD=np.array([den[u].sum() for u in units]);
        draws=rng.integers(n,size=(B,n)); row=num[draws].sum(1)/den[draws].sum(1)
        c=rng.integers(G,size=(B,G)); whole=sN[c].sum(1)/sD[c].sum(1)
        methods={'row':row,'whole_cluster':whole}
        if scenario=='stratified_clusters':
            a=np.c_[rng.integers(0,8,size=(B,8)),rng.integers(8,16,size=(B,8))];methods['stratified_cluster']=sN[a].sum(1)/sD[a].sum(1)
        if leaf is not None:
            ln=num.reshape(G,3,2).sum(2);ld=den.reshape(G,3,2).sum(2);child=rng.integers(3,size=(B,G,3));methods['two_stage']=ln[c[:,:,None],child].sum((1,2))/ld[c[:,:,None],child].sum((1,2))
        for method,v in methods.items():
            valid=np.isfinite(v);lo,hi=np.quantile(v[valid],[.025,.975]);raw.append(dict(scenario=scenario,replicate=r+1,method=method,n=n,point=point,valid_draws=int(valid.sum()),attempted=B,lower=lo,upper=hi,width=hi-lo,covered=int(lo<=10<=hi)))
summary=[]
for k in sorted(set((a['scenario'],a['method']) for a in raw)):
    a=[z for z in raw if (z['scenario'],z['method'])==k];p=np.mean([z['covered'] for z in a]);summary.append(dict(scenario=k[0],method=k[1],datasets=len(a),bootstrap_attempts=sum(z['attempted'] for z in a),failed_draws=sum(z['attempted']-z['valid_draws'] for z in a),coverage=p,mcse=np.sqrt(p*(1-p)/len(a)),mean_width=np.mean([z['width'] for z in a])))
check('all scenarios retained',len(raw)==2400);check('all intervals finite',all(np.isfinite(z['width']) for z in raw));check('attempt denominator',all(z['attempted']==B for z in raw));check('all summaries retain 300',all(z['datasets']==M for z in summary))
save('06B_reference_checks.csv',checks);save('06B_coverage_attempts.csv',raw);save('06B_coverage_summary.csv',summary)
print(summary);assert all(z['status']=='PASS' for z in checks)
