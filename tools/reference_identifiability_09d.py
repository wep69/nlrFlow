"""Independent mathematical references; does not run R implementation."""
import numpy as np, csv, itertools
from pathlib import Path
from scipy.optimize import minimize_scalar
from scipy.stats import chi2
out=Path(__file__).resolve().parents[1]/'inst/metadata/validation_09D'
checks=[]; geo=[]; sens=[]
def check(name,got,ref,tol):
    err=abs(got-ref); checks.append([name,got,ref,tol,'PASS' if err<=tol else 'FAIL'])
def geometry(J):
    norm=np.linalg.norm(J,axis=0); Z=J/np.where(norm>0,norm,1); d=np.linalg.svd(Z,compute_uv=False); rank=np.sum(d>d[0]*1e-8); return rank,d[0]/d[-1] if rank==J.shape[1] else np.inf
for name,x in [('early',np.linspace(.01,.1,20)),('wide',np.linspace(.1,30,20)),('single_dose',np.ones(20))]:
    a,k=8.,.3; J=np.column_stack((-np.expm1(-k*x),a*x*np.exp(-k*x))); w=np.linspace(1,2,len(x)); Q=J*np.sqrt(w[:,None]); rank,cond=geometry(Q); I=Q.T@Q/.2**2
    geo.append([name,rank,cond,*np.linalg.eigvalsh(I)])
    check(name+'_rank',rank,1 if name=='single_dose' else 2,0)
    check(name+'_weighted_information',np.max(abs(I-sum(np.outer(j,j)*v/.2**2 for j,v in zip(J,w)))),0,1e-9)
    for j in range(2):
        b=np.array([a,k]); h=1e-6*max(abs(b[j]),1); bp=b.copy();bm=b.copy();bp[j]+=h;bm[j]-=h
        f=lambda p:p[0]*(-np.expm1(-p[1]*x))
        check(name+f'_derivative_{j}',np.max(abs((f(bp)-f(bm))/(2*h)-J[:,j])),0,2e-7)
    if rank==2: check(name+'_unit_change',geometry(Q*np.array([1000,.001]))[1]/cond,1,1e-10)
check('wider_design_improves_condition',int(geo[1][2]<geo[0][2]),1,0)
rng=np.random.default_rng(191209); n=60000
A=rng.random((n,2)); B=rng.random((n,2))
for name,fun,exact in [('additive',lambda x:x[:,0]+2*x[:,1],[[.2,.2],[.8,.8]]),('interaction',lambda x:x[:,0]*x[:,1],[[3/7,4/7],[3/7,4/7]]),('inactive',lambda x:x[:,0],[[1,1],[0,0]])]:
    ya,yb=fun(A),fun(B); yab=[]
    for j in range(2):
        ab=A.copy();ab[:,j]=B[:,j];yab.append(fun(ab))
    yab=np.array(yab).T
    def est(i):
        a,b,c=ya[i],yb[i],yab[i];v=np.var(np.r_[a,b],ddof=1);return np.column_stack((np.mean((b[:,None]-np.mean(np.r_[a,b]))*(c-a[:,None]),axis=0)/v,np.mean((a[:,None]-c)**2,axis=0)/(2*v)))
    z=est(np.arange(n)); boot=np.stack([est(rng.integers(0,n,n)) for _ in range(60)]);se=boot.std(axis=0,ddof=1)
    for j in range(2):
        sens.append([name,j+1,*z[j],*se[j]])
        for l in range(2): check(f'{name}_{j}_{l}',z[j,l],exact[j][l],.025)
    check(name+'_finite_mcse',int(np.all(np.isfinite(se))),1,0)
# Morris unit-range effects on linear response, local derivative of a cubic.
for j,(slope,width) in enumerate([(2,2),(3,3)]):
    u=rng.uniform(0,.9,100); z=((slope*width*(u+.1))-(slope*width*u))/.1
    check(f'morris_mean_{j}',z.mean(),slope*width,1e-10);check(f'morris_sd_{j}',z.std(ddof=1),0,1e-10)
for h in [.1,.05]: check(f'cubic_central_{h}',((1+h)**3-(1-h)**3)/(2*h),3+h*h,1e-12)
# Simple local D design, exhaustive comparison on a small candidate set.
x=np.arange(5.); J=np.column_stack([np.ones(5),x]); score=lambda ids: np.linalg.slogdet(J[list(ids)].T@J[list(ids)]+np.eye(2)*1e-10)[1]
first=max(range(5),key=lambda i:score([i])); second=max((i for i in range(5) if i!=first),key=lambda i:score([first,i])); best=max(score(i) for i in itertools.combinations(range(5),2));check('small_greedy_vs_exhaustive',score([first,second]),best,1e-12)
# Conditional Gaussian profile for an exponential mean: nuisance amplitude eliminated analytically.
x=np.linspace(.2,8,20); y=7*(-np.expm1(-.4*x))+.05*np.sin(x*3)
for k in [.2,.4,.8]:
    f=-np.expm1(-k*x);a=np.dot(f,y)/np.dot(f,f);rss=np.sum((y-a*f)**2);r=minimize_scalar(lambda b:np.sum((y-b*f)**2));check(f'profile_rss_{k}',rss,r.fun,1e-10)
for filename,header,rows in [('09D_checks.csv',['check','value','reference','tolerance','status'],checks),('09D_geometry.csv',['scenario','rank','scaled_condition','information_eigen_min','information_eigen_max'],geo),('09D_sobol.csv',['scenario','parameter','S1','ST','mcse_S1','mcse_ST'],sens)]:
    with (out/filename).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(c[-1]=="PASS" for c in checks)}/{len(checks)} independent checks');assert all(c[-1]=='PASS' for c in checks)
