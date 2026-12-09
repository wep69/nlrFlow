#!/usr/bin/env python3
"""Independent teaching identities, NOT R or optional backend execution."""
from pathlib import Path
import csv, sys
import numpy as np
from scipy.stats import norm
from scipy.integrate import quad
from scipy.optimize import minimize_scalar
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]) if len(sys.argv)>1 else root/'inst/metadata/editorial_12E';out.mkdir(parents=True,exist_ok=True)
rows=[]
def check(v,metric,actual,expected,tol=1e-8):
 actual=float(actual);expected=float(expected);rows.append([v,metric,actual,expected,tol,'PASS' if np.isclose(actual,expected,rtol=tol,atol=tol) else 'FAIL'])
# v08: covariance of grand average, prediction variance
S=np.kron(np.eye(12),4*(.6*np.eye(6)+.4*np.ones((6,6))))
check('v08','grand_mean_variance',S.sum()/72**2,1/6)
check('v08','standard_error_ratio',np.sqrt(S.sum()/72**2/(4/72)),np.sqrt(3))
check('v08','future_observation_variance',np.diag(np.diag([.25,4])).sum(),4.25)
# v09: asymmetric loss and Gaussian quantile
u=np.array([2.,-2.]); loss=lambda u,t:np.maximum(t*u,(t-1)*u)
for t,target in [(.9,[1.8,.2]),(.5,[1,1])]:
 for i,(a,b) in enumerate(zip(loss(u,t),target)):check('v09',f'pinball_{t}_{i}',a,b)
q=6+2*norm.ppf(.9);check('v09','quantile_cdf',norm.cdf(q,6,2),.9)
# v10: whitening
x=np.arange(3);S=4*.5**abs(x[:,None]-x);e=np.array([1,-1,2]);z=np.linalg.solve(np.linalg.cholesky(S),e)
check('v10','whitened_quadratic',z@z,e@np.linalg.solve(S,e))
check('v10','mean_variance',S.sum()/9,22/9)
check('v10','adjacent_covariance',S[0,1],2);check('v10','endpoint_covariance',S[0,2],1)
# v11: marginal vs plug-in, lognormal moment
marg=np.mean(10*(-np.expm1(-5*np.array([.1,.5]))));plug=10*(-np.expm1(-5*.3))
check('v11','marginal_mean',marg,10-5*(np.exp(-.5)+np.exp(-2.5)))
check('v11','plugin_larger',plug>marg,True)
check('v11','lognormal_moment',quad(lambda z:np.exp(.2+z)*norm.pdf(z,0,.3),-3,3)[0],np.exp(.2+.3**2/2))
# v12: conjugate posterior numerical quadrature
x=np.arange(1,7);y=np.array([2,4,6,7,8,9]);g=-np.expm1(-.3*x);v=1/(.25+g@g);m=v*(g@y)
logf=lambda a: norm.logpdf(a,0,2)+norm.logpdf(y,a*g,1).sum(); f=lambda a:np.exp(logf(a)-logf(m));den=quad(f,m-20,m+20)[0]
check('v12','posterior_mean',quad(lambda a:a*f(a),m-20,m+20)[0]/den,m)
check('v12','posterior_variance',quad(lambda a:(a-m)**2*f(a),m-20,m+20)[0]/den,v)
check('v12','predictive_variance_difference',1+(-np.expm1(-.3*8))**2*v-(-np.expm1(-.3*8))**2*v,1)
# v21: gradient and mean-field
p=np.log([10,.3]); A,k=np.exp(p); mu=A*(-np.expm1(-k*x)); J=np.column_stack([mu,A*k*x*np.exp(-k*x)]); grad=J.T@(mu-y)
obj=lambda p:np.sum((np.exp(p[0])*(-np.expm1(-np.exp(p[1])*x))-y)**2)/2
h=1e-5
for j in range(2):
 e=np.eye(2)[j]*h;check('v21',f'gradient_{j}',(obj(p+e)-obj(p-e))/(2*h),grad[j],1e-6)
check('v21','meanfield_variance',1-.9**2, .19)
check('v21','meanfield_true_mass',2*norm.cdf(norm.ppf(.975)*np.sqrt(.19))-1,quad(norm.pdf,-norm.ppf(.975)*np.sqrt(.19),norm.ppf(.975)*np.sqrt(.19))[0])
# v24: censoring, truncation, EIV
check('v24','left_probability',quad(lambda y:norm.pdf(y,5,2),-np.inf,3)[0],norm.cdf(-1))
check('v24','interval_probability',quad(lambda y:norm.pdf(y,5,2),3,7)[0],norm.cdf(1)-norm.cdf(-1))
check('v24','truncated_mean',quad(lambda y:y*norm.pdf(y,5,2),5,np.inf)[0]/.5,5+2*np.sqrt(2/np.pi))
crit=lambda t:(2-t)**2+(7-1-2*t)**2
fit=minimize_scalar(crit);check('v24','profile_latent_predictor',fit.x,2.8,1e-6);check('v24','profile_criterion',fit.fun,.8);check('v24','unadjusted_criterion',crit(2),4)
# v25: rank and Gaussian conditioning
f=np.exp(.5)*np.arange(1,7);check('v25','rank',np.linalg.matrix_rank(np.column_stack([f,f])),1)
a=np.exp(-.5);Q=.2**2*(1-a*a)/2;Pp=a*a*.04+Q;mp=1+a*.2;K=Pp/(Pp+.01)
check('v25','process_variance',Q,quad(lambda s:.2**2*np.exp(-2*s),0,.5)[0])
check('v25','conditional_state_variance',(1-K)*Pp,1/(1/Pp+100))
check('v25','conditional_state_mean',mp+K*(1.05-mp),(mp/Pp+105)/(1/Pp+100))
# v26: held-out polynomial and covariance propagation
A,k=np.meshgrid(np.linspace(15,22,8),np.linspace(.2,.7,8));a=A.ravel();b=k.ravel();mat=lambda a,b:np.column_stack([np.ones_like(a),a,b,a*b,a*a,b*b]);coef=np.linalg.lstsq(mat(a,b),a*b/np.e,rcond=None)[0];A,k=np.meshgrid([15.5,19.5,21.5],[.23,.45,.68]);a=A.ravel();b=k.ravel();check('v26','held_out_rmse',np.sqrt(np.mean((mat(a,b)@coef-a*b/np.e)**2)),0)
V=np.array([[4,-.06],[-.06,.01]]);g=np.array([.4,20])/np.e;check('v26','propagated_variance',g@V@g,(.4**2*4+20**2*.01+2*.4*20*(-.06))/np.e**2)
check('v26','covariance_reduces_variance',g@V@g<np.sum(g*g*np.diag(V)),True)
check('v26','ABC_exact_mean',1.5/(1+.25),1.2);check('v26','ABC_exact_variance',1/(1+.25),.8)
with (out/'teaching_reference_checks.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['vignette','check','actual','expected','tolerance','status']);w.writerows(rows)
print(f'{sum(r[-1]=="PASS" for r in rows)}/{len(rows)} independent checks')
assert all(r[-1]=='PASS' for r in rows)
