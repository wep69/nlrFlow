#!/usr/bin/env python3
"""Independent numerical checks for 12E-R2 teaching examples, not native R execution."""
from pathlib import Path
import csv,sys,math
import numpy as np
from scipy.stats import norm,multivariate_normal,gamma,truncnorm
from scipy.integrate import quad
from scipy.optimize import minimize_scalar,brentq
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]) if len(sys.argv)>1 else root/'inst/metadata/editorial_12E_R2';out.mkdir(parents=True,exist_ok=True)
rows=[]
def check(v,name,a,b,tol=1e-8):
 a=float(a);b=float(b);rows.append([v,name,a,b,tol,'PASS' if np.isclose(a,b,rtol=tol,atol=tol) else 'FAIL'])
# v08: independent covariance construction and paired draw identities
for m in [3,6]:
 C=np.kron(np.eye(60//m),9*(.6*np.eye(m)+.4*np.ones((m,m))))
 check('v08',f'mean_variance_{m}',C.sum()/60**2,9*(1+(m-1)*.4)/60)
A1=np.arange(18,23);A2=A1+np.array([2,2.1,2.2,2.1,2]);k=np.array([.25,.28,.30,.32,.35]);g1=A1*k/math.e;g2=A2*k/math.e
check('v08','paired_contrast_max_error',max(abs(g2-g1-(A2-A1)*k/math.e)),0)
check('v08','paired_sd',np.std(g2-g1,ddof=1),np.std((A2-A1)*k/math.e,ddof=1))
check('v08','row_mean',np.mean(np.repeat([4,6,10],[2,4,8])),8)
check('v08','plot_mean',np.mean([4,6,10]),20/3)
# v09: derivative of Huber loss, scoring, mixture median
u=np.array([.5,8,.5]);j=np.array([1,1,30]);c=1.5
rho=lambda z:np.where(abs(z)<=c,z*z/2,c*abs(z)-c*c/2)
psi=(rho(u+1e-5)-rho(u-1e-5))/2e-5
for i,z in enumerate([.5,1.5,15]):check('v09',f'huber_score_{i}',(j*psi)[i],z,1e-8)
for i,(pred,expected) in enumerate([([6,8,10],2.8/3),([8,9,10],1.1/3)]):
 r=np.array([7,10,9])-pred;check('v09',f'pinball_{i}',np.maximum(.9*r,-.1*r).mean(),expected)
q=brentq(lambda x:.5*norm.cdf((x-4)/.5)+.5*norm.cdf((x-8)/2)-.5,0,12)
check('v09','mixture_median',q,4.8)
check('v09','lognormal_mean_ratio',quad(lambda z:math.exp(z)*norm.pdf(z,0,.5),-8,8)[0],math.exp(.125))
# v10: covariance and known Gaussian conditional and likelihood
for label,t in [('time',np.array([0,1,5])),('row',np.arange(3))]:
 C=.8**abs(t[:,None]-t);B=C[:2,:2];a=C[2,:2];b=np.array([1,-1]);mu=a@np.linalg.solve(B,b);v=1-a@np.linalg.solve(B,a)
 # Density as a ratio of joint and marginal densities; check at several points
 for x in [-1,0,1]:check('v10',f'{label}_conditional_density_{x}',multivariate_normal.pdf([*b,x],cov=C)/multivariate_normal.pdf(b,cov=B),norm.pdf(x,mu,math.sqrt(v)))
t=np.array([1,3,8]);s=np.array([.4,.8,1.2]);r=np.array([.2,-.5,1]);V=np.outer(s,s)*.7**abs(t[:,None]-t);L=np.linalg.cholesky(V);z=np.linalg.solve(L,r)
check('v10','cholesky_quadratic',z@z,r@np.linalg.solve(V,r));check('v10','cholesky_logdet',2*np.log(np.diag(L)).sum(),np.linalg.slogdet(V)[1]);check('v10','likelihood',.5*(3*np.log(2*np.pi)+2*np.log(np.diag(L)).sum()+z@z),-multivariate_normal.logpdf(r,cov=V))
# v11: independent quadrature of conditional random effects
for label,t in [('early',np.arange(1,5)),('late',np.array([12,16,20,24]))]:
 g=-np.expm1(-.2*t);r=2*g;v=1/(1+g@g/.25);m=v*(g@r)/.25
 logf=lambda b:norm.logpdf(b)+norm.logpdf(r,b*g,.5).sum();fun=lambda b:math.exp(logf(b)-logf(m));den=quad(fun,-10,10)[0]
 check('v11',label+'_conditional_mean',quad(lambda b:b*fun(b),-10,10)[0]/den,m)
 check('v11',label+'_conditional_var',quad(lambda b:(b-m)**2*fun(b),-10,10)[0]/den,v)
V=np.array([[1.9,1.5],[1.5,1.9]]);a=np.array([-1,1]);check('v11','paired_block_var',a@V@a,.8)
# v12: conjugate amplitudes with quadrature for both treatment datasets
x=np.array([2,4,6,8]);g=-np.expm1(-.3*x);v=1/(.25+g@g);means=[]
for label,y in [('A',np.array([4,7,8,9])),('B',np.array([5,8,10,11]))]:
 m=v*(2.5+g@y);logf=lambda a:norm.logpdf(a,10,2)+norm.logpdf(y,a*g,1).sum();fun=lambda a:math.exp(logf(a)-logf(m));den=quad(fun,m-15,m+15)[0]
 check('v12',label+'_mean',quad(lambda a:a*fun(a),m-15,m+15)[0]/den,m);check('v12',label+'_var',quad(lambda a:(a-m)**2*fun(a),m-15,m+15)[0]/den,v);means.append(m)
d=g[-1]*(means[1]-means[0]);sd=g[-1]*math.sqrt(2*v)
check('v12','benefit_mass',quad(lambda z:norm.pdf(z,d,sd),1,np.inf)[0],norm.sf(1,d,sd))
# v21: exact Hessian vs finite differences of gradient; gamma and scale
x=np.array([1,3,6,12]);y=np.array([2,5,8,10]);p=np.log([11,.3]);
def grad(p):
 A,k=np.exp(p);u=k*x;mu=A*(-np.expm1(-u));d=A*u*np.exp(-u);return np.column_stack((mu,d)).T@(mu-y)
A,k=np.exp(p);u=k*x;mu=A*(-np.expm1(-u));d=A*u*np.exp(-u);r=mu-y;J=np.column_stack((mu,d));H=J.T@J+np.array([[r@mu,r@d],[r@d,r@(d*(1-u))]])
Hfd=np.column_stack([(grad(p+e*1e-5)-grad(p-e*1e-5))/2e-5 for e in np.eye(2)])
for i in range(2):
 for j in range(2):check('v21',f'hessian_{i}{j}',Hfd[i,j],H[i,j],1e-7)
check('v21','scale_optimum',math.exp(minimize_scalar(lambda z:4*z+5*math.exp(-2*z),bounds=(-3,3),method='bounded').x),math.sqrt(2.5),1e-5)
check('v21','gamma_physical_mode',minimize_scalar(lambda x:-gamma.logpdf(x,2,scale=1/3),bounds=(.01,2),method='bounded').x,1/3,1e-5)
check('v21','gamma_log_coordinate_mode',math.exp(minimize_scalar(lambda z:3*math.exp(z)-2*z,bounds=(-5,3),method='bounded').x),2/3,1e-5)
# v24: probabilities, moments, profile and substitution expectation
for label,l,u in [('left',-np.inf,3),('interval',3,7)]:check('v24',label,quad(lambda y:norm.pdf(y,5,2),l,u)[0],norm.cdf(u,5,2)-norm.cdf(l,5,2))
check('v24','truncated_density',truncnorm.pdf(6,0,np.inf,loc=5,scale=2),2*norm.pdf(6,5,2));check('v24','selected_mean',truncnorm.mean(0,np.inf,loc=5,scale=2),5+2*math.sqrt(2/math.pi));check('v24','selected_var',truncnorm.var(0,np.inf,loc=5,scale=2),4*(1-2/math.pi))
fun=lambda z:(2-z)**2/.25+(7-1-2*z)**2;opt=minimize_scalar(fun);check('v24','latent_x',opt.x,2.5);check('v24','latent_profile',opt.fun,2)
for mu in [1,2,4,6]:
 z=2-mu;mean=mu*norm.sf(z)+norm.pdf(z)+norm.cdf(z);exact=quad(lambda y:y*norm.pdf(y,mu,1),2,np.inf)[0]+norm.cdf(2,mu,1)
 check('v24',f'substitution_mean_{mu}',mean,exact)
# v25: rank, profiling, filter vs direct Gaussian conditioning including missing observations
J=lambda x:np.column_stack((12*(-np.expm1(-.2*x)),12*.2*x*np.exp(-.2*x)))
def cond(x):
 M=J(x);M=M/np.linalg.norm(M,axis=0);return np.linalg.cond(M)
check('v25','wide_design_better',cond(np.linspace(.05,.3,6))>cond(np.linspace(.5,25,6)),True)
t=np.array([.25,.5,.75,1,1.25,1.5]);y=12*(-np.expm1(-.2*t))+np.array([.01,-.02,.01,.02,-.01,0]);g=lambda k:-np.expm1(-k*t);ah=lambda k:g(k)@y/(g(k)@g(k));obj=lambda a,k:np.sum((a*g(k)-y)**2)/2
check('v25','profile_not_above_slice',all(obj(ah(k),k)<=obj(ah(.2),k)+1e-12 for k in np.linspace(.05,.8,100)),True)
t=np.array([0,.5,1.5,3,4]);y=np.array([1.1,np.nan,.8,1.2,np.nan]);kap=.8;q=.3;r=.15;P0=.05;v=q*q/(2*kap);V=v*np.exp(-kap*abs(t[:,None]-t))+(P0-v)*np.exp(-kap*(t[:,None]+t));m=1;P=P0
for i in range(len(t)):
 dt=0 if i==0 else t[i]-t[i-1];a=math.exp(-kap*dt);mp=1+a*(m-1);Pp=a*a*P+v*(1-a*a);past=np.where(np.isfinite(y[:i]))[0]
 def direct(ids):
  if len(ids)==0:return 1,V[i,i]
  C=V[np.ix_(ids,ids)]+np.eye(len(ids))*r*r;b=V[i,ids];return 1+b@np.linalg.solve(C,y[ids]-1),V[i,i]-b@np.linalg.solve(C,b)
 dm,dv=direct(past);check('v25',f'predict_mean_{i}',mp,dm);check('v25',f'predict_var_{i}',Pp,dv)
 if np.isfinite(y[i]):K=Pp/(Pp+r*r);m=mp+K*(y[i]-mp);P=(1-K)*Pp
 else:m=mp;P=Pp
 dm,dv=direct(np.where(np.isfinite(y[:i+1]))[0]);check('v25',f'filter_mean_{i}',m,dm);check('v25',f'filter_var_{i}',P,dv)
# v26: GP conditional, exact gamma integral, ABC moments via two independent quadratures
x=np.array([0,1]);y=np.array([0,1]);K=np.exp(-.5*(x[:,None]-x)**2)+.01*np.eye(2);vs=[]
for z in [.5,3]:
 k=np.exp(-.5*(z-x)**2);mu=k@np.linalg.solve(K,y);vv=1-k@np.linalg.solve(K,k);C=np.block([[K,k[:,None]],[k[None,:],np.ones((1,1))]]);prec=np.linalg.inv(C)
 check('v26',f'gp_mean_{z}',mu,-prec[-1,:2]@y/prec[-1,-1]);check('v26',f'gp_var_{z}',vv,1/prec[-1,-1]);vs.append(vv)
check('v26','gp_farther_variance',vs[0]<vs[1],True)
h=lambda k:20*(-np.expm1(-5*k));m=20*(1-(10/15)**4);v=400*((10/20)**4-(10/15)**8)
check('v26','gamma_response_mean',quad(lambda k:h(k)*gamma.pdf(k,4,scale=.1),0,np.inf)[0],m);check('v26','gamma_response_var',quad(lambda k:(h(k)-m)**2*gamma.pdf(k,4,scale=.1),0,np.inf)[0],v)
for e in [.1,.5,1]:
 w=lambda z:norm.pdf(z,0,2)*(norm.cdf(1.5+e-z)-norm.cdf(1.5-e-z));Z=quad(w,-20,20)[0];m=quad(lambda z:z*w(z),-20,20)[0]/Z;v=quad(lambda z:(z-m)**2*w(z),-20,20)[0]/Z
 a=(1.5-e)/math.sqrt(5);b=(1.5+e)/math.sqrt(5);tm,tv=truncnorm.stats(a,b,loc=0,scale=math.sqrt(5),moments='mv')
 check('v26',f'ABC_mean_{e}',m,.8*tm);check('v26',f'ABC_var_{e}',v,.8+.64*tv)
with (out/'reference_checks.csv').open('w',newline='') as fh:
 w=csv.writer(fh);w.writerow(['vignette','check','actual','expected','tolerance','status']);w.writerows(rows)
print(f'{sum(r[-1]=="PASS" for r in rows)}/{len(rows)} independent checks')
assert all(r[-1]=='PASS' for r in rows),[r for r in rows if r[-1]!='PASS']
