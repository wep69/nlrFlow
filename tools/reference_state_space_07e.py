"""Exact scalar OU recursion vs independently conditioned dense Gaussian law."""
from pathlib import Path
import csv
import numpy as np
from scipy.stats import multivariate_normal, norm
from scipy.linalg import solve
ROOT=Path(__file__).resolve().parents[1]; OUT=ROOT/'inst/metadata/state_space_07E'
rng=np.random.default_rng(7005); checks=[]; fixtures=[]
def check(case,criterion,actual,expected,atol=2e-9):
    error=float(np.max(np.abs(np.asarray(actual)-np.asarray(expected))))
    checks.append(dict(case=case,criterion=criterion,max_abs_error=error,tolerance=atol,status='PASS' if error<=atol else 'FAIL'))
for name,t,theta,mu,sx,sy,m0,P0,missing in [
    ('regular',np.arange(20)*.2,1.,1.,.2,.1,1.,.04,[]),
    ('irregular',np.r_[0,np.cumsum(rng.uniform(.05,.8,19))],.35,2.,.5,.2,1.,.3,[]),
    ('missing',np.arange(20)*.3,.8,1.,.3,.15,.5,.2,[0,4,5,10,19]),
    ('deterministic_process',np.arange(20)*.1,.6,1.,0.,.2,.6,.1,[]),
    ('slow_drift',np.arange(20)*.01,1e-5,1.,.1,.1,1.,.02,[3,8]),
    ('noise_dominant',np.arange(20)*.5,2.,1.,.05,.8,1.,.02,[7])]:
    n=len(t); tau=t-t[0]; mean=mu+np.exp(-theta*tau)*(m0-mu)
    marginal=P0*np.exp(-2*theta*tau)+sx*sx*(-np.expm1(-2*theta*tau))/(2*theta)
    # Build the latent covariance from the Markov law, not from the filter.
    C=np.exp(-theta*np.abs(t[:,None]-t[None,:]))*marginal[np.minimum.outer(np.arange(n),np.arange(n))]
    V=C+sy*sy*np.eye(n); y=rng.multivariate_normal(mean,V); y[missing]=np.nan
    m=m0; P=P0; prior=[]; post=[]; innovation=[]; loglik=[]; denseprior=[]; densepost=[]
    def cond(i,ix):
        if not len(ix):return mean[i],C[i,i]
        cross=C[i,ix]; mat=V[np.ix_(ix,ix)]
        return mean[i]+cross@solve(mat,y[ix]-mean[ix],assume_a='pos'),C[i,i]-cross@solve(mat,cross,assume_a='pos')
    for i in range(n):
        q=0.
        if i:
            dt=t[i]-t[i-1]; a=np.exp(-theta*dt); q=sx*sx*(-np.expm1(-2*theta*dt))/(2*theta); m=mu+a*(m-mu); P=a*a*P+q
        S=P+sy*sy; prior.append((m,P)); ix=np.flatnonzero(np.isfinite(y[:i])); denseprior.append(cond(i,ix)); ll=np.nan; z=np.nan
        if np.isfinite(y[i]):
            e=y[i]-m; z=e/np.sqrt(S); ll=norm.logpdf(y[i],m,np.sqrt(S)); K=P/S; m=m+K*e; P=(1-K)**2*P+K*K*sy*sy
        loglik.append(ll); innovation.append(z); post.append((m,P)); densepost.append(cond(i,np.flatnonzero(np.isfinite(y[:i+1]))))
        fixtures.append(dict(case=name,t=t[i],y=y[i],theta=theta,mu=mu,sigma_x=sx,sigma_y=sy,m0=m0,P0=P0,prior_mean=prior[-1][0],prior_var=prior[-1][1],process_increment=q,observation_var=sy*sy,innovation_var=S,posterior_mean=m,posterior_var=P,normalized=z,loglik=ll))
    prior,post,dp,dpost=map(np.asarray,(prior,post,denseprior,densepost)); ix=np.flatnonzero(np.isfinite(y))
    for j,col in enumerate(('mean','var')):
        check(name,'prior_'+col,prior[:,j],dp[:,j]); check(name,'posterior_'+col,post[:,j],dpost[:,j])
    check(name,'joint_loglik',np.nansum(loglik),multivariate_normal.logpdf(y[ix],mean[ix],V[np.ix_(ix,ix)]))
    check(name,'standardized_innovation',np.asarray(innovation)[ix],(y[ix]-dp[ix,0])/np.sqrt(dp[ix,1]+sy*sy))
    check(name,'variance_nonnegative',np.minimum(post[:,1],0),0)
    check(name,'posterior_not_larger',np.maximum(post[:,1]-prior[:,1],0),0)
    if missing: check(name,'missing_update_skipped',post[missing],prior[missing])
for fn,data in [('07E_reference_checks.csv',checks),('07E_reference_data.csv',fixtures)]:
    with (OUT/fn).open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(data[0])); w.writeheader(); w.writerows(data)
print(f'{sum(r["status"]=="PASS" for r in checks)}/{len(checks)} checks; {len(fixtures)} fixture rows; six cases')
assert all(r['status']=='PASS' for r in checks)
