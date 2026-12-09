"""Independent Python references, not execution of the R implementation."""
import numpy as np, csv, time, sys
from pathlib import Path
from scipy.special import ndtri
from scipy.stats import qmc, norm
from scipy.special import roots_hermitenorm
from scipy.optimize import least_squares
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/propagation_06E';out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(20261207)
def write(name, rows):
 with (out/name).open('w',newline='') as f:
  w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def root(V):
 e,U=np.linalg.eigh(V);return U*np.sqrt(np.maximum(e,0))
def moments(Y,w=None):
 if w is None:w=np.ones(len(Y))/len(Y)
 m=w@Y;return m,(Y-m).T@(w[:,None]*(Y-m))
def cub(mu,V,fun):
 L=root(V);return fun(np.vstack([mu+np.sqrt(len(mu))*L.T,mu-np.sqrt(len(mu))*L.T]))
def delta(mu,V,fun):
 m=fun(mu[None,:])[0];h=1e-5;J=np.column_stack([(fun((mu+np.eye(len(mu))[j]*h)[None,:])-fun((mu-np.eye(len(mu))[j]*h)[None,:]))[0]/(2*h) for j in range(len(mu))]);return m,J@V@J.T
# Gaussian-coordinate functionals of positive Michaelis-Menten parameters.
def phys(z):
 A,K=np.exp(z).T; x=10.; cost=.15
 return np.column_stack([A*x/(K+x),A*(x-K*np.log1p(x/K)),np.clip(np.sqrt(A*K/cost)-K,0,x),K])
mu=np.log([10.,3.]); V=np.array([[.12**2,.012],[.012,.25**2]])
checks=[]
def check(name,actual,expected,tol=1e-10):
 ok=bool(np.allclose(actual,expected,atol=tol,rtol=tol)); checks.append(dict(check=name,max_abs_error=float(np.max(np.abs(np.asarray(actual)-expected))),tolerance=tol,status='PASS' if ok else 'FAIL'));assert ok,name
A=np.array([[2.,-1.],[1.,3.]])
for name,W in [('full',V),('singular',np.array([[1.,2.],[2.,4.]])),('zero',np.zeros((2,2)))]:
 m,C=moments(cub(mu,W,lambda x:x@A.T));check(name+' affine mean',m,A@mu);check(name+' affine covariance',C,A@W@A.T)
H=qmc.Halton(2,scramble=False).random(6)[1:];check('Halton base 2',H[:,0],np.array([.5,.25,.75,.125,.625]));check('Halton base 3',H[:,1],np.array([1/3,2/3,1/9,4/9,7/9]))
# Independent high-order Gaussian quadrature.
def gh(mu,V,fun,n):
 t,w=roots_hermitenorm(n);z=np.array(np.meshgrid(t,t)).reshape(2,-1).T;ww=np.outer(w,w).ravel()/(2*np.pi);Y=fun(mu+z@root(V).T);return moments(Y,ww)
for j in [0,1]:
 m,C=gh(mu,V,lambda z:np.exp(z),48);check('lognormal mean '+str(j),m[j],np.exp(mu[j]+V[j,j]/2));check('lognormal variance '+str(j),C[j,j],np.exp(2*mu[j]+V[j,j])*np.expm1(V[j,j]))
m,C=gh(mu,V,np.exp,48);check('lognormal cross covariance',C[0,1],np.exp(mu.sum()+np.trace(V)/2)*np.expm1(V[0,1]))
# Higher quadrature order for nonsmooth constrained optimum; convergence diagnostic not assertion.
rows=[];refs=[]
for scenario, VV in [('moderate',V),('wide',V*4)]:
 ref,refC=gh(mu,VV,phys,160);ref2,refC2=gh(mu,VV,phys,100)
 for j,name in enumerate(['mean_at_10','auc_0_10','economic_optimum','Km']):refs.append(dict(scenario=scenario,target=name,mean_gh160=ref[j],sd_gh160=np.sqrt(refC[j,j]),mean_diff_100_160=abs(ref[j]-ref2[j]),sd_diff_100_160=abs(np.sqrt(refC[j,j])-np.sqrt(refC2[j,j]))))
 for meth in ['delta','cubature','mc','qmc']:
  for n in ([1] if meth=='delta' else [4] if meth=='cubature' else [128,512,2048]):
   for rep in range(1 if meth in ['delta','cubature'] else 16):
    t=time.perf_counter();mcse=np.full(4,np.nan)
    if meth=='delta':m,C=delta(mu,VV,phys);evals=5
    elif meth=='cubature':m,C=moments(cub(mu,VV,phys));evals=4
    else:
     base=qmc.Halton(2,scramble=False).random(n+1)[1:];Ys=[]
     for b in range(8):
      z=rng.normal(size=(n,2)) if meth=='mc' else ndtri((base+rng.random(2))%1)
      Ys.append(phys(mu+z@root(VV).T))
     m,C=moments(np.vstack(Ys));mcse=np.std([y.mean(0) for y in Ys],axis=0,ddof=1)/np.sqrt(8);evals=n*8
    elapsed=time.perf_counter()-t
    for j,name in enumerate(['mean_at_10','auc_0_10','economic_optimum','Km']):rows.append(dict(scenario=scenario,target=name,method=meth,points_per_batch=n,replicate=rep+1,evaluations=evals,mean=m[j],sd=np.sqrt(C[j,j]),abs_mean_error=abs(m[j]-ref[j]),abs_sd_error=abs(np.sqrt(C[j,j])-np.sqrt(refC[j,j])),mean_mcse=mcse[j],elapsed_seconds=elapsed))
write('06E_reference_checks.csv',checks);write('06E_quadrature_reference.csv',refs);write('06E_propagation_attempts.csv',rows)
summary=[]
for k in sorted({(r['scenario'],r['target'],r['method'],r['points_per_batch']) for r in rows}):
 rr=[r for r in rows if (r['scenario'],r['target'],r['method'],r['points_per_batch'])==k];summary.append(dict(zip(['scenario','target','method','points_per_batch'],k),replicates=len(rr),evaluations=rr[0]['evaluations'],rmse_mean=np.sqrt(np.mean([r['abs_mean_error']**2 for r in rr])),rmse_sd=np.sqrt(np.mean([r['abs_sd_error']**2 for r in rr])),median_seconds=np.median([r['elapsed_seconds'] for r in rr])))
write('06E_propagation_summary.csv',summary)
# Same fitted data for local Gaussian and residual bootstrap comparison; not coverage.
compare=[];fits=[]
x=np.linspace(.3,10,40)
def fit(y,start):
 z=least_squares(lambda z:np.exp(z[0])*x/(np.exp(z[1])+x)-y,start,bounds=([-5,-5],[8,8]));return z
for i in range(30):
 y=10*x/(3+x)+rng.normal(0,.35,len(x));z=fit(y,mu);valid=z.success and np.linalg.matrix_rank(z.jac)==2
 if not valid:fits.append(dict(dataset=i+1,parent_accepted=False,bootstrap_attempted=0,bootstrap_valid=0));continue
 est=z.x;res=-z.fun;W=np.linalg.inv(z.jac.T@z.jac)*np.dot(res,res)/(len(x)-2);pred=y-res;ec=(res-res.mean())*np.sqrt(len(x)/(len(x)-2));draws=[]
 for j in range(199):
  zz=fit(pred+rng.choice(ec,len(x),replace=True),est)
  if zz.success and np.linalg.matrix_rank(zz.jac)==2 and not np.any(zz.active_mask):draws.append(zz.x)
 fits.append(dict(dataset=i+1,parent_accepted=True,bootstrap_attempted=199,bootstrap_valid=len(draws)))
 if not draws:continue
 bm,bc=moments(phys(np.array(draws))); dm,dc=delta(est,W,phys);cm,cc=moments(cub(est,W,phys));qm,qc=moments(phys(est+ndtri((qmc.Halton(2,scramble=True,seed=i).random(4096)))@root(W).T))
 for j,target in enumerate(['mean_at_10','auc_0_10','economic_optimum','Km']):
  for method,m,C in [('bootstrap',bm,bc),('delta',dm,dc),('cubature',cm,cc),('scrambled_halton_reference',qm,qc)]:compare.append(dict(dataset=i+1,target=target,method=method,mean=m[j],sd=np.sqrt(C[j,j]),bootstrap_valid=len(draws)))
write('06E_bootstrap_comparison.csv',compare);write('06E_fit_attempts.csv',fits)
print(len(checks),'checks;',len(rows),'propagation records;',len(summary),'summary groups;',sum(r['bootstrap_attempted'] for r in fits),'bootstrap attempts;',sum(r['bootstrap_valid'] for r in fits),'accepted')
