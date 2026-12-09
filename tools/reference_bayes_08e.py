"""Independent SBC reference, not execution of R or native Bayesian engines."""
from pathlib import Path
import numpy as np
from scipy.stats import norm, truncnorm, binom
import csv
p=Path(__file__).resolve().parents[1]/'inst/metadata/bayes_08E'
rng=np.random.default_rng(8205); N=2000; M=99; B=10; level=.95
checks=[]; metrics=[]; hist=[]
def check(name,condition):
    checks.append((name,'PASS' if condition else 'FAIL'))
def score(name,truth,draws,eligible=True):
    less=(draws<truth[:,None]).sum(1); ties=(draws==truth[:,None]).sum(1)
    ranks=less+rng.integers(0,ties+1)
    count=np.bincount(ranks*B//(M+1),minlength=B)
    tail=int(np.floor((1-level)*(M+1)/2)); cov=np.mean((ranks>=tail)&(ranks<=M-tail))
    lo,hi=binom.ppf([.05/(2*B*9),1-.05/(2*B*9)],N,1/B)
    flag=bool(np.any((count<lo)|(count>hi)))
    metrics.append((name,N,M,cov,np.mean(draws.mean(1)-truth),np.sqrt(np.mean((draws.mean(1)-truth)**2)),flag if eligible else 'not_applicable'))
    for j,c in enumerate(count):hist.append((name,j+1,int(c),N/B,lo if eligible else '',hi if eligible else ''))
    check(name+': ranks in range', np.all((ranks>=0)&(ranks<=M)))
    check(name+': counts conserve replicates',count.sum()==N)
    return cov,flag
# Discrete rank bin mass, including nondivisible sizes.
for m,b in [(99,10),(18,7),(2,3),(5,4),(100,9)]:
    r=np.arange(m+1); cnt=np.bincount(r*b//(m+1),minlength=b)
    analytic=np.array([int(np.ceil((j+1)*(m+1)/b))-int(np.ceil(j*(m+1)/b)) for j in range(b)])
    check(f'bin mass M={m} B={b}',np.array_equal(cnt,analytic))
# Gaussian prior + nonlinear known shape; exact posterior for unknown amplitude.
g=1-np.exp(-.3*np.arange(1,7)); theta=rng.normal(size=N); y=theta[:,None]*g+rng.normal(size=(N,len(g)))
v=1/(1+g@g); mu=v*(y@g); eps=rng.normal(size=(N,M)); exact=mu[:,None]+np.sqrt(v)*eps
c,f=score('nonlinear_amplitude_exact',theta,exact); check('exact amplitude rank mass within 0.02',abs(c-.96)<.02)
c,f=score('gaussian_laplace_reference',theta,mu[:,None]+np.sqrt(v)*rng.normal(size=(N,M))); check('Gaussian Laplace reference mass within 0.02',abs(c-.96)<.02)
c,f=score('biased_location',theta,exact+1.5*np.sqrt(v)); check('location bias flagged',f)
c,f=score('underdispersed',theta,mu[:,None]+.3*np.sqrt(v)*eps);check('underdispersion flagged',f and c<.7)
# Correlated posterior: prior N(0,I), y=theta1-theta2+N(0,0.1^2).
a=rng.normal(size=(N,2)); h=np.array([1.,-1.]); noise=.1; yy=a@h+rng.normal(0,noise,N)
P=np.eye(2)+np.outer(h,h)/noise**2; V=np.linalg.inv(P); mm=yy[:,None]*(V@h)/noise**2
mf=mm[:,0,None]+rng.normal(size=(N,M))/np.sqrt(P[0,0]); c,f=score('meanfield_reference',a[:,0],mf); check('meanfield underdispersion flagged',f and c<.5)
# Exact marginal posterior but repeated identical draws: not eligible for iid envelope.
c,f=score('dependent_repeated_draws',theta,np.repeat(exact[:,:1],M,axis=1),False);check('dependence extreme ranks',c==0)
# Bernoulli prior, uninformative likelihood, tie randomization.
z=rng.binomial(1,.4,N); d=rng.binomial(1,.4,(N,M)); c,f=score('discrete_ties',z,d);check('ties calibrated mass within .02',abs(c-.96)<.02)
# ABC exact rejection target for scalar normal model: draw pseudo-observation
# from prior predictive truncated to acceptance window, then draw its posterior.
t=rng.normal(size=N); obs=t+rng.normal(size=N); epsabc=2.; scale=np.sqrt(2.)
pseudo=truncnorm.rvs((obs[:,None]-epsabc)/scale,(obs[:,None]+epsabc)/scale,scale=scale,size=(N,M),random_state=rng)
abc=pseudo/2+rng.normal(0,np.sqrt(.5),(N,M));score('abc_epsilon_2_reference',t,abc)
# Negative control: prior-only marginal ranks can look uniform; likelihood test quantity exposes issue.
prior=rng.normal(size=(N,M)); score('prior_only_loglik_quantity',-.5*(obs-t)**2,-.5*(obs[:,None]-prior)**2)
for name,header,rows in [('08E_reference_checks.csv',['check','status'],checks),('08E_metrics.csv',['scenario','n_sim','n_draws','rank_coverage','bias','rmse','envelope_flag'],metrics),('08E_histograms.csv',['scenario','bin','observed','expected','lower','upper'],hist)]:
    with (p/name).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(x[1]=="PASS" for x in checks)}/{len(checks)} independent checks; {len(metrics)} scenarios')
assert all(x[1]=='PASS' for x in checks)
