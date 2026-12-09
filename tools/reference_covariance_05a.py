#!/usr/bin/env python3
"""Independent Python numerical anchors, NOT an execution of the R adapter."""
from pathlib import Path
import csv, sys, json
import numpy as np
from scipy.optimize import least_squares
from scipy.stats import t
import scipy, statsmodels, statsmodels.api as sm
from statsmodels.stats.sandwich_covariance import cov_cluster
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path.cwd();out.mkdir(parents=True,exist_ok=True)
rows=[]; details=[]
types=['model','HC0','HC1','HC2','HC3','CR0','CR1']
def ck(case,method,check,a,b,tol=1e-8):
    a=np.asarray(a);b=np.asarray(b);err=float(np.max(np.abs(a-b)));scale=max(float(np.max(np.abs(b))),1e-14);rel=err/scale
    rows.append(dict(case=case,method=method,check=check,max_absolute_error=err,scaled_error=rel,tolerance=tol,status='PASS' if np.isfinite(rel) and rel<=tol else 'FAIL',scope='Independent Python; R NOT RUN'))
def covs(J,z,grp):
    n,p=J.shape; scales=np.linalg.norm(J,axis=0);U,d,V=np.linalg.svd(J/scales,full_matrices=False)
    assert min(d)>1e-8*max(d)
    A=(V.T/d/scales[:,None])@U.T;h=np.sum(U**2,axis=1)
    G=len(np.unique(grp));S=np.stack([np.sum((A*z)[:,grp==i],axis=1) for i in np.unique(grp)])
    vals={'model':A@A.T*(z@z)/(n-p),'HC0':(A*z)@(A*z).T,'HC1':(A*z)@(A*z).T*n/(n-p),
          'HC2':(A*(z/np.sqrt(1-h)))@(A*(z/np.sqrt(1-h))).T,'HC3':(A*(z/(1-h)))@(A*(z/(1-h))).T,
          'CR0':S.T@S,'CR1':S.T@S*G/(G-1)*(n-1)/(n-p)}
    return vals,h
rng=np.random.default_rng(20261207)
x=np.tile(np.linspace(.5,12,10),24);grp=np.repeat(np.arange(24),10);w=np.tile(np.linspace(1,3,10),24)
for name,weighted,nonlinear in [('linear_iid',False,False),('linear_weighted',True,False),('nonlinear_iid',False,True),('nonlinear_weighted_cluster',True,True)]:
    W=w if weighted else np.ones(len(x));sw=np.sqrt(W)
    if nonlinear:
        y=8*x/(2+x)+rng.normal(0,.08,len(x))*(1+.1*x)+np.repeat(rng.normal(0,.09,24),10)
        mu=lambda b:b[0]*x/(b[1]+x)
        jac=lambda b:np.column_stack([x/(b[1]+x),-b[0]*x/(b[1]+x)**2])
        fit=least_squares(lambda b:sw*(mu(b)-y),[7,1],jac=lambda b:sw[:,None]*jac(b),ftol=1e-13,xtol=1e-13,gtol=1e-13)
        b=fit.x;z=sw*(y-mu(b));J=sw[:,None]*jac(b)
    else:
        X=np.column_stack([np.ones(len(x)),x]);y=X@np.array([2.,.6])+rng.normal(0,.2,len(x))*(1+.1*x)
        f=sm.WLS(y,X,weights=W).fit();b=f.params;z=sw*(y-X@b);J=sw[:,None]*X
    vals,h=covs(J,z,grp)
    # Independent implementation in Statsmodels on the local whitened linear problem.
    local=sm.OLS(z+J@b,J).fit()
    refs={'model':local.cov_params(),**{k:getattr(local,'cov_'+k) for k in ['HC0','HC1','HC2','HC3']},
          'CR0':cov_cluster(local,grp,use_correction=False),'CR1':cov_cluster(local,grp,use_correction=True)}
    for k in types:
        ck(name,k,'local covariance vs Statsmodels',vals[k],refs[k],1e-7)
        ck(name,k,'common weight multiplier invariance',covs(J*np.sqrt(7),z*np.sqrt(7),grp)[0][k],vals[k])
        # Change parameter coordinates by a diagonal matrix and transform covariance back.
        D=np.diag([100.,.01]);v2=covs(J@D,z,grp)[0][k]
        ck(name,k,'parameter scale equivariance',D@v2@D,vals[k])
        df=len(np.unique(grp))-1 if k.startswith('CR') else len(x)-len(b)
        half=t.ppf(.975,df)*np.sqrt(np.diag(vals[k]));details.append(dict(case=name,method=k,n=len(x),p=len(b),clusters=len(np.unique(grp)) if k.startswith('CR') else '',reference_df=df,se1=np.sqrt(vals[k][0,0]),se2=np.sqrt(vals[k][1,1]),halfwidth1=half[0],halfwidth2=half[1],scope='Independent local linear approximation; no coverage claim'))
    ck(name,'leverage','sum of diagonal hat values',sum(h),len(b))
    ck(name,'CR1','finite sample factor',vals['CR1'],vals['CR0']*24/23*(len(x)-1)/(len(x)-len(b)))
    ck(name,'HC1','finite sample factor',vals['HC1'],vals['HC0']*len(x)/(len(x)-len(b)))
    ck(name,'model','rank and covariance geometry',np.linalg.matrix_rank(J),len(b))
for file,records in [('05A_reference_checks.csv',rows),('05A_covariance_examples.csv',details)]:
    with (out/file).open('w',newline='') as f:
        wri=csv.DictWriter(f,fieldnames=list(records[0]));wri.writeheader();wri.writerows(records)
(out/'05A_reference_environment.json').write_text(json.dumps({'numpy':np.__version__,'scipy':scipy.__version__,'statsmodels':statsmodels.__version__,'seed':20261207,'R':'NOT RUN'},indent=2)+'\n')
print('Independent checks',sum(r['status']=='PASS' for r in rows),'/',len(rows),'max scaled error',max(r['scaled_error'] for r in rows))
for r in rows:
    if r['status']!='PASS':print(r)
assert all(r['status']=='PASS' for r in rows)
