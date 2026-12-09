#!/usr/bin/env python3
"""Independent SciPy/analytic references; not execution of R."""
import numpy as np, csv, sys
from scipy.optimize import least_squares, brentq
from scipy.stats import chi2, f
from pathlib import Path
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/inference_05C'
out.mkdir(parents=True,exist_ok=True); checks=[]; profiles=[]
def check(case,kind,a,b,tol=1e-7):
 a=np.asarray(a);b=np.asarray(b);err=float(np.max(np.abs(a-b)/np.maximum(1,np.abs(b))));checks.append(dict(case=case,check=kind,scaled_error=err,tolerance=tol,status='PASS' if err<=tol else 'FAIL'))
def geom(J,H,s):
 p=J.shape[1];Q,R=np.linalg.qr(J);L=np.linalg.inv(R);B=np.einsum('ia,nij,jb->nab',L,H,L);T=np.einsum('nm,mij->nij',Q@Q.T,B);N=B-T
 return np.array([s*np.sqrt((np.sum(np.trace(A,axis1=1,axis2=2)**2)+2*np.sum(A*A))/(p+2)) for A in [N,T]])
x=np.linspace(1,12,50);y=8*x/(2+x)+.07*np.sin(3*x)
for case,w in [('unweighted',np.ones_like(x)),('weighted',1+np.arange(1,51)/50)]:
 res=lambda b:np.sqrt(w)*(y-b[0]*x/(b[1]+x)); opt=least_squares(res,[7,1.5],gtol=1e-13,ftol=1e-13,xtol=1e-13); a,b=opt.x;rss=np.sum(opt.fun**2);n=len(x);J=np.column_stack([x/(b+x),-a*x/(b+x)**2])*np.sqrt(w)[:,None]; V=rss/(n-2)*np.linalg.inv(J.T@J);sd=np.sqrt(V[1,1]);
 def prof(k):
  v=x/(k+x);aa=np.sum(w*v*y)/np.sum(w*v*v);return np.sum(w*(y-aa*v)**2),aa
 for k in b+sd*np.linspace(-4,4,9):
  rr,aa=prof(k); o=least_squares(lambda q:res([q[0],k]),[a],gtol=1e-13,xtol=1e-13,ftol=1e-13);check(case,'conditional RSS',rr,np.sum(o.fun**2));check(case,'conditional coefficient',aa,o.x[0]);profiles.append(dict(case=case,b=k,a_conditional=aa,LR=n*np.log(rr/rss)))
 cutoff=chi2.ppf(.95,1);fun=lambda k:n*np.log(prof(k)[0]/rss)-cutoff
 for end in [brentq(fun,b-5*sd,b),brentq(fun,b,b+5*sd)]:check(case,'profile endpoint LR',n*np.log(prof(end)[0]/rss),cutoff)
 H=np.zeros((n,2,2));H[:,0,1]=H[:,1,0]=-x/(b+x)**2*np.sqrt(w);H[:,1,1]=2*a*x/(b+x)**3*np.sqrt(w);s=np.sqrt(rss/(n-2));g=geom(J,H,s)
 # Direct angular integral in orthonormal tangent coordinates, p=2.
 Q,R=np.linalg.qr(J);L=np.linalg.inv(R);t=np.arange(8192)*2*np.pi/8192;u=L@np.vstack([np.cos(t),np.sin(t)]);D=np.einsum('it,nij,jt->nt',u,H,u);T=Q@(Q.T@D);N=D-T;ref=s*np.sqrt(2)*np.sqrt([np.mean(np.sum(N*N,axis=0)),np.mean(np.sum(T*T,axis=0))]);check(case,'RMS sphere integral',g,ref)
 scale=np.diag([100,.01]);check(case,'linear reparameterization',geom(J@scale,np.einsum('ia,nij,jb->nab',scale,H,scale),s),g);check(case,'weight scale invariance',geom(J*3,H*3,s*3),g)
 check(case,'two dimensional fixed LR',n*np.log(np.sum(res(opt.x)**2)/rss),0);check(case,'critical reference',1/np.sqrt(f.ppf(.95,2,48)),np.sqrt(1/f.ppf(.95,2,48)))
J=np.ones((6,1))*4;H=np.ones((6,1,1))*2;check('scalar','pure parameter effects',geom(J,H,1),[0,2/(16*np.sqrt(6))]);check('linear','zero Hessian',geom(np.column_stack([np.ones(6),np.arange(6)]),np.zeros((6,2,2)),1),[0,0])
for name,rows in [('05C_reference_checks.csv',checks),('05C_profile_examples.csv',profiles)]:
 with (out/name).open('w',newline='') as fp: wr=csv.DictWriter(fp,fieldnames=rows[0]);wr.writeheader();wr.writerows(rows)
print(f'{sum(r["status"]=="PASS" for r in checks)}/{len(checks)} independent checks; max scaled error {max(r["scaled_error"] for r in checks):.4g}');assert all(r['status']=='PASS' for r in checks)
