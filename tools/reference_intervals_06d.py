"""Independent Python/SciPy references; R NOT RUN. Two-parameter nonlinear fits."""
import csv, sys
from pathlib import Path
import numpy as np
from scipy.optimize import minimize_scalar
from scipy.stats import norm, bootstrap
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/bootstrap_06D';out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(20261207)
def write(name,rows):
    with (out/name).open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def bca(b,est,j):
    p=(np.sum(b<est)+.5*np.sum(b==est))/len(b)
    if not 0<p<1:return None
    u=np.mean(j)-j
    if not np.max(np.abs(u))>0:return None
    u=u/np.max(np.abs(u));a=np.sum(u**3)/(6*np.sum(u*u)**1.5);z=norm.ppf(p);v=z+norm.ppf([.025,.975]);den=1-a*v
    if np.any(den<=0):return None
    probs=norm.cdf(z+v/den)
    return np.quantile(b,probs),probs,a,z
checks=[]
def ck(name,x,y,tol=1e-10):
    x=float(x);y=float(y);checks.append(dict(check=name,computed=x,reference=y,abs_error=abs(x-y),status='PASS' if np.isclose(x,y,rtol=tol,atol=tol) else 'FAIL'))
for i,d in enumerate([np.arange(1.,21.),np.exp(np.arange(12.)/4),np.array([0.,0,0,1,1,2,3,5,8,13])]):
    res=bootstrap((d,),np.mean,method='BCa',n_resamples=1999,random_state=123+i)
    b=res.bootstrap_distribution;est=d.mean();j=(d.sum()-d)/(len(d)-1)
    lim,p,a,z=bca(b,est,j)
    for k,ref in enumerate(res.confidence_interval):ck(f'scipy BCa {i} endpoint {k}',lim[k],ref)
    for method in ['percentile','basic']:
        r=bootstrap((d,),np.mean,method=method,n_resamples=0,bootstrap_result=res)
        q=np.quantile(b,[.025,.975]);q=q if method=='percentile' else 2*est-q[::-1]
        for k,ref in enumerate(r.confidence_interval):ck(f'scipy {method} {i} endpoint {k}',q[k],ref)
b=np.linspace(1,3,401);q=2-.4*np.quantile((b-2)/.2,[.975,.025]);ck('studentized lower',q[0],.1);ck('studentized upper',q[1],3.9)
ck('nominal expected tail count R399',399*.025,9.975);ck('nominal expected tail count R1999',1999*.025,49.975)
ck('BCa constant jackknife unavailable',int(bca(b,2,np.ones(5)) is None),1)
ck('BCa extreme bias unavailable',int(bca(b,9,np.arange(5.)) is None),1)
def opt(v,k,ratio):return float(np.clip(np.sqrt(v*k/ratio)-k,0,12))
for v,k in [(10.,3.),(8.,1.5),(13.,5.)]:
    for ratio in [.05,1.,4.]:
        a=opt(v,k,ratio);f=lambda x:v*x/(k+x)-ratio*x
        r=minimize_scalar(lambda x:-f(x),bounds=(0,12),method='bounded',options={'xatol':1e-12})
        ck(f'margin {v},{k},{ratio}',f(a),max(f(0),f(12),f(r.x)),1e-9)
write('06D_reference_checks.csv',checks);assert all(r['status']=='PASS' for r in checks)
# Exact linear minimizer Vmax conditional on Km; bounded log-Km local search.
def fit(x,y):
    def profile(t,ret=False):
        k=np.exp(t);a=x/(k+x);den=a@a
        if den<=0:return np.inf
        v=(a@y)/den;e=y-v*a;rss=e@e
        return (v,k,rss,a,e) if ret else rss
    lo,hi=np.log(.03),np.log(100.)
    s=minimize_scalar(profile,bounds=(lo,hi),method='bounded',options={'xatol':1e-8})
    v,k,rss,a,e=profile(s.x,True)
    if not s.success or s.x-lo<1e-5 or hi-s.x<1e-5 or v<=0:return None
    J=np.column_stack([a,-v*x/(k+x)**2]);scale=np.linalg.norm(J,axis=0)
    if np.any(scale<=0):return None
    _,sv,Vh=np.linalg.svd(J/scale,full_matrices=False)
    if sv[-1]<=1e-8*sv[0] or rss<=0:return None
    cov=((Vh.T/sv**2)@Vh)/np.outer(scale,scale)*rss/(len(x)-2)
    return np.array([v,k]),np.sqrt(np.diag(cov))
attempts=[];fits=[];sensitivity=[];datasets=120;R=399;truth=np.array([10.,3.])
for n in [30,80]:
    x=np.linspace(0,12,n)
    for i in range(datasets):
        y=truth[0]*x/(truth[1]+x)+rng.normal(0,.45,n)
        parent=fit(x,y);bs=[];ss=[];jack=[]
        for j in range(R):
            ids=rng.integers(0,n,n);r=fit(x[ids],y[ids])
            if r is not None:bs.append(r[0]);ss.append(r[1])
        for j in range(n):
            mask=np.arange(n)!=j;r=fit(x[mask],y[mask]);jack.append(r[0] if r is not None else [np.nan,np.nan])
        B=np.asarray(bs).reshape(-1,2);S=np.asarray(ss).reshape(-1,2);J=np.asarray(jack)
        fits.append(dict(n=n,dataset=i+1,parent_accepted=int(parent is not None),n_attempted=R,n_accepted=len(B),n_jackknife=n,n_jackknife_valid=int(np.sum(np.isfinite(J).all(axis=1)))))
        def record(target,method,lim,true,valid,tail=np.nan,boundary=np.nan):
            valid_interval=lim is not None and np.all(np.isfinite(lim)) and lim[0]<=lim[1]
            attempts.append(dict(n=n,dataset=i+1,target=target,method=method,truth=true,n_attempted=R,n_usable=valid,valid=int(valid_interval),covered=int(valid_interval and lim[0]<=true<=lim[1]),lower=lim[0] if valid_interval else '',upper=lim[1] if valid_interval else '',width=lim[1]-lim[0] if valid_interval else '',expected_tail=tail if np.isfinite(tail) else '',boundary_fraction=boundary if np.isfinite(boundary) else ''))
        for k,target in enumerate(['Vmax','Km']):
            for method in ['percentile','basic','bca','studentized']:
                lim=None;tail=np.nan
                if parent is not None and len(B)>=10:
                    est,se=parent[0][k],parent[1][k];q=np.quantile(B[:,k],[.025,.975]);tail=len(B)*.025
                    if method=='percentile':lim=q
                    elif method=='basic':lim=2*est-q[::-1]
                    elif method=='studentized':lim=est-se*np.quantile((B[:,k]-est)/S[:,k],[.975,.025])
                    elif len(B)==R and np.isfinite(J).all():
                        a=bca(B[:,k],est,J[:,k]);
                        if a is not None:lim=a[0];tail=len(B)*min(a[1][0],1-a[1][1])
                record(target,method,lim,truth[k],len(B),tail)
                if method in ('percentile','bca') and lim is not None:
                    for nr in (99,199,399):
                        z=B[:nr,k];tail2=len(z)*.025;qq=np.quantile(z,[.025,.975])
                        if method=='bca':
                            aa=bca(z,est,J[:,k]);qq=aa[0] if aa is not None else None
                            if aa is not None:tail2=len(z)*min(aa[1][0],1-aa[1][1])
                        sensitivity.append(dict(n=n,dataset=i+1,target=target,method=method,R=nr,valid=int(qq is not None),covered=int(qq is not None and qq[0]<=truth[k]<=qq[1]),max_endpoint_change=float(np.max(np.abs(qq-lim))) if qq is not None else '',expected_tail=tail2 if qq is not None else ''))
        for ratio,target in [(1.,'EONR_interior'),(10/3,'EONR_boundary')]:
            b=np.clip(np.sqrt(B[:,0]*B[:,1]/ratio)-B[:,1],0,12);true=opt(*truth,ratio)
            lim=np.quantile(b,[.025,.975]) if parent is not None and len(b)>=2 else None
            record(target,'percentile_descriptive',lim,true,len(b),len(b)*.025,np.mean((b==0)|(b==12)) if len(b) else np.nan)
    print('finished',n,flush=True)
write('06D_fit_attempts.csv',fits);write('06D_interval_attempts.csv',attempts)
summary=[]
for key in sorted({(r['n'],r['target'],r['method']) for r in attempts}):
    z=[r for r in attempts if (r['n'],r['target'],r['method'])==key];v=[r for r in z if r['valid']];cov=sum(r['covered'] for r in z);p=cov/len(z);pc=cov/len(v) if v else np.nan
    summary.append(dict(n=key[0],target=key[1],method=key[2],datasets=len(z),valid=len(v),covered=cov,coverage_all=p,mcse_all=np.sqrt(p*(1-p)/len(z)),coverage_conditional=pc,mean_width=np.mean([r['width'] for r in v]) if v else '',median_width=np.median([r['width'] for r in v]) if v else '',mean_usable=np.mean([r['n_usable'] for r in z]),low_tail_count=sum(r['expected_tail']!='' and r['expected_tail']<10 for r in v),mean_boundary_fraction=np.mean([r['boundary_fraction'] for r in v]) if v and v[0]['boundary_fraction']!='' else ''))
write('06D_coverage_summary.csv',summary)
write('06D_tail_sensitivity_attempts.csv',sensitivity)
ss=[]
for key in sorted({(r['n'],r['target'],r['method'],r['R']) for r in sensitivity}):
    z=[r for r in sensitivity if (r['n'],r['target'],r['method'],r['R'])==key];v=[r for r in z if r['valid']]
    ss.append(dict(n=key[0],target=key[1],method=key[2],R=key[3],datasets=len(z),valid=len(v),coverage_all=sum(r['covered'] for r in z)/len(z),median_max_endpoint_change=np.median([r['max_endpoint_change'] for r in v]),median_expected_tail=np.median([r['expected_tail'] for r in v])))
write('06D_tail_sensitivity_summary.csv',ss)
print(len(checks),'checks;',len(fits),'parent attempts;',sum(r['n_attempted'] for r in fits),'bootstrap refits;',len(attempts),'interval attempts')
