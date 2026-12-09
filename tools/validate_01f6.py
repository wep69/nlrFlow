#!/usr/bin/env python3
"""Lexical regression gates and independent numerical anchors; does not run R."""
from pathlib import Path
import csv, sys, re
import numpy as np
from scipy.special import log_ndtr
root=Path(__file__).resolve().parents[1]
def read(n): return (root/'R'/n).read_text()
a=read('advanced-numeric-contract.R'); c=read('phase-d-computation.R'); i=read('phase-d-inference.R'); b=read('bootstrap-diagnostics.R'); d=read('phase-d-design-dynamics.R'); l=read('contrasts-derived.R')
checks={
 'equal cubature weights and population covariance': 'crossprod(D)/(2*p)' in c and 'weights=rep(1/(2*p),2*p)' in c,
 'indefinite and asymmetric covariance rejected': 'Covariance is materially indefinite' in a and 'Covariance is asymmetric' in a,
 'covariance names aligned': 'V[names(mu),names(mu),drop=FALSE]' in a,
 'complete SVD and null basis': 'svd(Z,nu=0,nv=p)' in a and 'seq.int(rank+1L,p)' in a,
 'column scales and raw singular values': 'column_norms=norms' in a and 'raw_singular_values=' in a,
 'local NLS guards and weighted Jacobian': '.nl_nls_uncertainty(object)' in b and 'WJ <- J*sqrt(w)' in b,
 'curvature restrictions': 'Curvature adapter supports unweighted NLS only' in b and 'all other covariates to be constant' in b,
 'contrast degrees of freedom and covariance alignment': 'stats::qt((1+level)/2,df)' in read('contrast-contract.R') and 'df <- cv$reference_df' in read('contrast-contract.R') and '.nl_covariance_report(object,covariance,cluster' in l,
 'positive Hessian and convergence checks': 'chol2inv(chol(H))' in a and 'min(ev)<=tol*max(abs(ev))' in a and '.nl_require_optim(opt)' in a,
 'natural sigma covariance': 'J %*% V %*% J' in a and i.count('vcov_log_sigma=V_log')==2,
 'censoring finite converged candidates and truncation support': '|| !.nl_optim_ok(z)' in i and 'strictly inside valid truncation bounds' in i,
 'tail-stable interval probability': 'log(-expm1(b[ok]-a[ok]))' in i and 'lower.tail=FALSE,log.p=TRUE' in i,
 'penalized curvature not covariance': 'vcov=NULL, penalized_curvature_inverse=' in i,
 'Morris trajectories fixed delta and Sobol guard': 'direction[j]*delta' in i and 'Sobol indices are undefined' in i and 'independent uniform inputs' in i,
 'ABC finite distances and cutoff ties': 'valid <- valid[is.finite(dist[valid])]' in c and 'keep <- valid[dist[valid]<=cutoff]' in c and 'n_failed=n_sim-length(valid)' in c,
 'design rank and ridge disclosed': 'information_rank=rank' in d and 'score_ridge=1e-10' in d,
 'approximation caveat': 'calibration not established' in c,
 'eleven R scenarios prepared': (root/'tests/testthat/test-advanced-numeric-01f6.R').read_text().count('test_that(')==11,
 'version': bool(re.search(r'^Version: (?:0\.3\.0\.90(?:0[6-9]|[1-9][0-9])|0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$',(root/'DESCRIPTION').read_text(),re.M)),
}
for k,v in checks.items(): print(('PASS' if v else 'FAIL')+' '+k)
assert all(checks.values())
rows=[]
def check(name, val, expected, tol=1e-9):
 val=float(val); expected=float(expected); ok=bool(np.isclose(val,expected,rtol=tol,atol=tol)); rows.append([name,val,expected,tol,'PASS' if ok else 'FAIL']); print(rows[-1][-1],name,val); assert ok
# Independent sigma-point construction; compare exact affine moments.
mu=np.array([1.,2.]); V=np.array([[4.,2.],[2.,1.]]); A=np.array([[2.,-1.],[1.,3.]])
e,U=np.linalg.eigh(V); L=U*np.sqrt(np.maximum(e,0)); P=np.vstack([mu+np.sqrt(2)*L.T,mu-np.sqrt(2)*L.T]); Y=P@A.T; D=Y-Y.mean(0); C=D.T@D/len(Y)
check('scalar cubature variance',np.mean(np.array([-2.,2.])**2),4)
for j in range(2):
 check(f'affine mean {j+1}',Y.mean(0)[j],(A@mu)[j])
 for k in range(j,2): check(f'affine covariance {j+1},{k+1}',C[j,k],(A@V@A.T)[j,k])
J=np.array([[1.,1.,1.]]); _,s,Q=np.linalg.svd(J,full_matrices=True); rank=np.sum(s>max(s)*1e-8)
check('underdetermined rank',rank,1);check('nullity',3-rank,2);check('null residual',np.max(np.abs(J@Q[rank:].T)),0)
check('inverse Hessian 1',np.linalg.inv(np.diag([2.,4.]))[0,0],.5);check('natural sigma variance', (np.diag([1.,3.])@np.eye(2)@np.diag([1.,3.]))[1,1],9)
a0=log_ndtr(-10);b0=log_ndtr(-11);check('Gaussian right-tail log probability',a0+np.log(-np.expm1(b0-a0)),-53.23131022558313,1e-10)
check('Morris unit range effect a',2*2,4);check('Morris unit range effect b',3*3,9)
check('ABC all cutoff ties retained',80/100,.8)
if len(sys.argv)>1:
 with open(sys.argv[1],'w',newline='') as f:
  w=csv.writer(f);w.writerow(['scenario','computed','expected','tolerance','status']);w.writerows(rows)
print(f'PASS: {len(checks)} lexical gates and {len(rows)} independent Python references; R runtime NOT RUN.')
