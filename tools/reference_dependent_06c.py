"""Independent conditional known-Km reference; not execution of R package."""
import numpy as np, pandas as pd, sys
from pathlib import Path
from scipy.linalg import toeplitz
out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(20261207); n=60; B=399; M=250
x=np.linspace(.2,20,n); a=x/(3+x); A=10.; h=a*a/(a@a); p=a/(a@a); g=np.repeat(np.arange(12),5)
checks=[]
def check(name,err,tol=1e-12): checks.append(dict(check=name,error=float(err),tolerance=tol,status='PASS' if err<=tol else 'FAIL'))
def support(dist):
 if dist=='mammen': return np.array([(1-np.sqrt(5))/2,(1+np.sqrt(5))/2]),np.array([(np.sqrt(5)+1)/(2*np.sqrt(5)),(np.sqrt(5)-1)/(2*np.sqrt(5))])
 if dist=='webb': return np.array([-np.sqrt(1.5),-1,-np.sqrt(.5),np.sqrt(.5),1,np.sqrt(1.5)]),np.ones(6)/6
 return np.array([-1.,1.]),np.ones(2)/2
for d in ['rademacher','mammen','webb']:
 v,q=support(d);check(d+' mean',abs(v@q));check(d+' variance',abs(v**2@q-1));check(d+' third moment',abs(v**3@q-(d=='mammen')))
check('weighted projection leverage sum',abs(h.sum()-1))
for L in [3,6,12]:
 z=np.sin(np.arange(n)); pool=np.arange(n-L+1)[:,None]+np.arange(L); check(f'moving centered pool L={L}',np.max(abs((z[pool]-z[pool].mean(0)).mean(0))))
 check(f'circular marginal L={L}',abs(z[(np.arange(n)[:,None]+np.arange(L))%n].mean(0)-z.mean()).max())
rows=[]
for scenario in ['hetero','cluster','ar1']:
 for r in range(M):
  if scenario=='hetero': e=rng.normal(size=n)*(.1+.4*x/20)
  elif scenario=='cluster': e=rng.normal(0,.35,12)[g]+rng.normal(0,.12,n)
  else:
   e=np.empty(n); e[0]=rng.normal(0,.3); innovations=rng.normal(0,.3*np.sqrt(1-.7**2),n-1)
   for i in range(1,n):e[i]=.7*e[i-1]+innovations[i-1]
  y=A*a+e; est=p@y; res=y-a*est; z=(res-res.mean())*np.sqrt(n/(n-1))
  methods=[('iid_residual',None,None),('wild_rademacher_HC2','rademacher','HC2')]
  if scenario=='hetero':methods += [('wild_mammen_HC3','mammen','HC3'),('wild_webb_HC2','webb','HC2')]
  if scenario=='cluster':methods += [('wild_cluster_rademacher','rademacher','cluster'),('wild_cluster_webb','webb','cluster')]
  if scenario=='ar1':methods += [(f'{k}_{L}',k,L) for k in ['moving','circular','stationary'] for L in [3,6,12]]
  for label,kind,option in methods:
   if kind is None: noise=z[rng.integers(n,size=(B,n))]
   elif kind in ['rademacher','mammen','webb']:
    v,q=support(kind); mult=rng.choice(v,size=(B,12 if option=='cluster' else n),p=q)
    if option=='cluster': noise=res*mult[:,g]
    else: noise=res*mult/(1-h)**(.5 if option=='HC2' else 1)
   else:
    L=option
    if kind=='stationary':
     ids=np.empty((B,n),int);ids[:,0]=rng.integers(n,size=B)
     for i in range(1,n):ids[:,i]=np.where(rng.random(B)<1/L,rng.integers(n,size=B),(ids[:,i-1]+1)%n)
     noise=z[ids]
    else:
     starts=rng.integers(n-L+1 if kind=='moving' else n,size=(B,int(np.ceil(n/L))))
     ids=((starts[:,:,None]+np.arange(L))%n).reshape(B,-1)[:,:n]; noise=z[ids]
     if kind=='moving': noise=noise-z[np.arange(n-L+1)[:,None]+np.arange(L)].mean(0)[np.arange(n)%L]
   draws=est+np.sum(noise*p,axis=1); lo,hi=np.quantile(draws,[.025,.975]); rows.append((scenario,r+1,label,B,est,lo,hi,int(lo<=A<=hi),hi-lo))
df=pd.DataFrame(rows,columns=['scenario','replicate','method','draws','estimate','lower','upper','covered','width']);df.to_csv(out/'06C_coverage_attempts.csv',index=False)
s=df.groupby(['scenario','method'],sort=False).agg(datasets=('covered','size'),coverage=('covered','mean'),mean_width=('width','mean'),draws=('draws','sum')).reset_index();s['mcse']=np.sqrt(s.coverage*(1-s.coverage)/s.datasets);s.to_csv(out/'06C_coverage_summary.csv',index=False)
check('all intervals finite',int(not np.isfinite(df[['lower','upper','width']]).all().all()));check('ordered endpoints',int((df.width<0).sum()));pd.DataFrame(checks).to_csv(out/'06C_reference_checks.csv',index=False); assert all(c['status']=='PASS' for c in checks)
print(s.to_string(index=False));print(len(df),df.draws.sum(),len(checks))
