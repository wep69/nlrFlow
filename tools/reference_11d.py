"""Independent mathematical reference, not execution of nlrFlow in R."""
import csv
from pathlib import Path
import numpy as np
from scipy.stats import t, norm
root=Path(__file__).resolve().parents[1]/'inst/metadata/validation_11D'
root.mkdir(parents=True,exist_ok=True)
checks=[]; rows=[]; post=[]
def ck(name,a,b,atol=1e-10):
    ok=bool(np.allclose(a,b,atol=atol,rtol=0)); checks.append((name,'PASS' if ok else 'FAIL')); assert ok,name
cases=[('equivalent',.05,.04,30,-.3,.3,'equivalent'),('imprecise',.05,.5,30,-.3,.3,'inconclusive'),('benefit',.8,.1,30,-.3,.3,'benefit'),('harm',-.8,.1,30,-.3,.3,'harm'),('different_but_uncertain',.25,.04,30,-.3,.3,'inconclusive'),('asymmetric_log_ratio',np.log(1.02),.02,np.inf,np.log(.9),np.log(1.1),'equivalent'),('boundary',.3,.1,18,-.3,.3,'inconclusive')]
P=[]
for name,e,s,df,L,U,label in cases:
    dist=norm if np.isinf(df) else t(df)
    pL=dist.sf((e-L)/s); pU=dist.cdf((e-U)/s)
    p=np.array([max(pL,pU),dist.sf((e-U)/s),dist.cdf((e-L)/s),pL,2*dist.sf(abs(e/s))]);P.append(p)
    q=dist.ppf(.95); lo,hi=e-q*s,e+q*s
    classification=next((k for k,v in zip(['equivalent','benefit','harm'],p[:3]) if v<.05),'inconclusive')
    ck(name+' TOST vs CI',p[0]<.05,lo>L and hi<U)
    ck(name+' benefit vs lower bound',p[1]<.05,lo>U)
    ck(name+' harm vs upper bound',p[2]<.05,hi<L)
    ck(name+' noninferiority vs lower bound',p[3]<.05,lo>L)
    ck(name+' class',classification==label,True)
    ck(name+' equality test vs CI',p[4]<.05,abs(e)>dist.ppf(.975)*s)
    rows.append([name,e,s,df,L,U,*p,lo,hi,classification])
p=np.array(P).ravel(order='F'); order=np.argsort(p); holm=np.empty_like(p); holm[order]=np.minimum(1,np.maximum.accumulate((len(p)-np.arange(len(p)))*p[order])); bonf=np.minimum(1,len(p)*p)
ck('Holm no smaller than raw',np.all(holm>=p-1e-14),True)
ck('Holm no larger than Bonferroni',np.all(holm<=bonf+1e-14),True)
ck('Holm monotone',np.all(np.diff(holm[order])>=0),True)
# Independent closed-form Holm value, max over preceding ordered p values.
ck('Holm direct ordered formula',holm[order],[min(1,max((len(p)-j)*p[order[j]] for j in range(i+1))) for i in range(len(p))])
for row,a,b in zip(rows,holm.reshape((-1,5),order='F'),bonf.reshape((-1,5),order='F')):row.extend([*a,*b])
# Posterior mass from deterministic midpoint quantiles: discrepancy <= 2/N per interval.
N=20000
for name,mu,sd,L,U in [('centered',0,.1,-.3,.3),('beneficial',.5,.15,-.3,.3),('harmful',-.5,.15,-.3,.3),('wide',0,1,-.3,.3)]:
    d=norm(mu,sd); x=d.ppf((np.arange(N)+.5)/N)
    a=np.array([np.mean(x<L),np.mean((x>L)&(x<U)),np.mean(x>U),np.mean((x==L)|(x==U))]); expected=[d.cdf(L),d.cdf(U)-d.cdf(L),d.sf(U),0]
    ck(name+' analytic mass',a,expected,2/N);ck(name+' sum',a.sum(),1)
    ck(name+' noninferiority',np.mean(x>L),d.sf(L),1/N)
    post.append([name,N,L,U,*a,np.mean(x>L),*expected])
x=np.array([-2,-1,0,1,2]);L=-1;U=1
a=[np.mean(x<L),np.mean((x>L)&(x<U)),np.mean(x>U),np.mean((x==L)|(x==U))]
ck('discrete boundary mass',a,[.2,.2,.2,.4]);ck('discrete mass sum',sum(a),1);ck('discrete noninferiority',np.mean(x>L),.6)
post.append(['discrete',len(x),L,U,*a,np.mean(x>L),.2,.2,.2,.4])
# Repeated-sampling check under known standard error. At either equivalence
# boundary the IUT rejection probability cannot exceed alpha. Simultaneous
# family simulation has two true null equivalence claims; Holm controls them.
rng=np.random.default_rng(1104); Nsim=100000; se=.10; L=-.3; U=.3
est=rng.normal([L,U],se,size=(Nsim,2)); pL=norm.sf((est-L)/se); pU=norm.cdf((est-U)/se)
peq=np.maximum(pL,pU); crit=norm.ppf(.95)
ck('simulation TOST identity',peq<.05,(est-crit*se>L)&(est+crit*se<U))
rejection=np.mean(peq<.05,axis=0); fwer=np.mean(np.min(peq,axis=1)<.025)
ck('boundary type I within MC tolerance',np.all(rejection<=.055),True)
ck('two-equivalence Holm first rejection within MC tolerance',fwer<=.055,True)
def write(name,header,data):
    with (root/name).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(data)
claims=['equivalence','benefit','harm','noninferiority','difference']
write('11D_wald_reference.csv',['scenario','estimate','se','df','L','U',*['p_'+s for s in claims],'tost_lower','tost_upper','classification',*['holm_'+s for s in claims],*['bonferroni_'+s for s in claims]],rows)
write('11D_posterior_reference.csv',['scenario','draws','L','U','harm','rope','benefit','boundary','noninferior','exact_harm','exact_rope','exact_benefit','exact_boundary'],post)
write('11D_simulation.csv',['n','seed','lower_boundary_rejection','upper_boundary_rejection','two_equivalence_holm_fwer'],[[Nsim,1104,*rejection,fwer]])
write('11D_reference_checks.csv',['check','status'],checks)
print(f'{len(checks)}/{len(checks)} checks; boundary rejection={rejection}; two-equivalence Holm FWER={fwer:.5f}')
