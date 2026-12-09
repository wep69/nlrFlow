#!/usr/bin/env python3
"""Independent change-of-measure and normal-normal conjugate checks (not R execution)."""
from pathlib import Path
import csv, numpy as np
from scipy.special import expit, log_expit
from scipy.stats import norm, lognorm, beta
from scipy.integrate import quad
p=Path(__file__).resolve().parents[1]/'inst/metadata/bayes_08A'; p.mkdir(exist_ok=True)
checks=[]; fixtures=[]
def check(case,metric,actual,expected,atol=1e-9,rtol=1e-8):
    ok=bool(np.isclose(actual,expected,atol=atol,rtol=rtol))
    checks.append([case,metric,actual,expected,atol,rtol,'PASS' if ok else 'FAIL'])
# Different distributions with known pullbacks, evaluated without R.
for z in [-12,-6,-3,-1,0,1,3,6,12]:
    x=np.exp(z); lj=z
    expected=norm.logpdf(z,loc=.4,scale=1.3)
    got=lognorm.logpdf(x,s=1.3,scale=np.exp(.4))+lj
    check('lognormal','log_density_'+str(z),got,expected)
    fixtures.append(['positive',z,0,1,x,lj,expected])
    a,b=-2.,5.; u=expit(z); t=a+(b-a)*u
    lj=np.log(b-a)+log_expit(z)+log_expit(-z)
    got=beta.logpdf((t-a)/(b-a),2,3)-np.log(b-a)+lj
    expected=np.log(12)+2*log_expit(z)+3*log_expit(-z)
    check('scaled_beta','log_density_'+str(z),got,expected)
    fixtures.append(['bounded',z,a,b,t,lj,expected])
    check('identity','log_density_'+str(z),norm.logpdf(z),norm.logpdf(z))
    fixtures.append(['identity',z,0,1,z,0,norm.logpdf(z)])
    if abs(z)<=6:
        h=1e-5
        check('positive','jacobian_fd_'+str(z),np.log((np.exp(z+h)-np.exp(z-h))/(2*h)),z,1e-7)
        check('bounded','jacobian_fd_'+str(z),np.log((b-a)*(expit(z+h)-expit(z-h))/(2*h)),lj,1e-7)
# Integrate density and physical moments using analytic reference distributions.
for name,den,transform,mean,second in [
    ('lognormal',lambda z:norm.pdf(z,.4,1.3),np.exp,np.exp(.4+1.3**2/2),np.exp(.8+2*1.3**2)),
    ('scaled_beta',lambda z:np.exp(np.log(12)+2*log_expit(z)+3*log_expit(-z)),lambda z:-2+7*expit(z),.8,49*(2*3/(5**2*6))+.8**2)]:
    for k,ex in enumerate([1,mean,second]):
        got=quad(lambda z: den(z)*transform(z)**k,-30,30,epsabs=1e-10)[0]
        check(name,'physical_moment_'+str(k),got,ex,1e-8)
# Known conjugate posterior: independently integrate likelihood times prior.
post=[]
for name,m0,s0,sigma,y in [('weak',0,4,1,[.1,.7,1.2]),('informative',1,.4,2,[0,1,3,4]),('conflict',-2,.6,.8,[1,1.4,2])]:
    y=np.asarray(y); v=1/(1/s0**2+len(y)/sigma**2); m=v*(m0/s0**2+y.sum()/sigma**2)
    fun=lambda t: np.exp(norm.logpdf(t,m0,s0)+norm.logpdf(y,t,sigma).sum())
    den=quad(fun,-40,40,epsabs=1e-15)[0]
    mean=quad(lambda t:t*fun(t),-40,40,epsabs=1e-15)[0]/den
    var=quad(lambda t:(t-m)**2*fun(t),-40,40,epsabs=1e-15)[0]/den
    check(name,'posterior_mean',mean,m);check(name,'posterior_variance',var,v)
    for i,yi in enumerate(y):post.append([name,i+1,yi,m0,s0,sigma,m,v])
for fname,header,rows in [('08A_reference_checks.csv',['case','metric','actual','expected','atol','rtol','status'],checks),('08A_transform_fixtures.csv',['type','z','lower','upper','theta','log_jacobian','log_density'],fixtures),('08A_conjugate_fixtures.csv',['case','row','y','prior_mean','prior_sd','sigma','posterior_mean','posterior_variance'],post)]:
    with (p/fname).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(rows)
print(f'{sum(x[-1]=="PASS" for x in checks)}/{len(checks)} independent checks; {len(fixtures)} transformation rows; {len(post)} conjugate data rows')
assert all(x[-1]=='PASS' for x in checks)
