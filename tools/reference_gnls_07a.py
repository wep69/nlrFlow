"""Independent SciPy references, not an execution of R or nlme.
Ten covariance shapes, full nonlinear mean estimated; variance/correlation
shape known for this algebraic benchmark. Estimated-shape ML is a separate test.
"""
from pathlib import Path
import numpy as np, pandas as pd
from scipy.linalg import cholesky, solve_triangular, block_diag
from scipy.optimize import least_squares, minimize_scalar, minimize
from scipy.stats import t
import sys
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/gnls_07A'
out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(7122026); rows=[]; checks=[]; fixtures=[]; est=[]
def ck(case,name,a,b,tol=1e-7):
    err=float(np.max(np.abs(np.asarray(a)-np.asarray(b)))/max(1.,np.max(np.abs(b))))
    checks.append(dict(case=case,check=name,error=err,tolerance=tol,status='PASS' if err<=tol else 'FAIL'))
def mean(x,b):return b[0]*x/(b[1]+x)
def jac(x,b):return np.column_stack([x/(b[1]+x),-b[0]*x/(b[1]+x)**2])
def fit_known(x,y,S):
    L=cholesky(S,lower=True); W=lambda a:solve_triangular(L,a,lower=True)
    f=least_squares(lambda z:W(y-mean(x,np.exp(z))),np.log([8.,2.5]),jac=lambda z:-W(jac(x,np.exp(z))*np.exp(z)),max_nfev=500,ftol=1e-12,xtol=1e-12,gtol=1e-12)
    b=np.exp(f.x); r=y-mean(x,b); J=jac(x,b); w=W(r); JW=W(J); n=len(y); s2=w@w/(n-2); V=np.linalg.inv(JW.T@JW)*s2
    return b,r,w,J,JW,V,s2,f.success
# 4 independent groups, 12 times each; irregular CAR1 time.
x=np.tile(np.linspace(1,12,12),4); g=np.repeat(np.arange(4),12); ti=np.tile(np.arange(12),4); n=len(x); truth=np.array([9.,3.]); sigma=.25
scenarios=['constant','varFixed','varPower','varIdent','varExp','varConstPower','AR1','CAR1','varPower_AR1','CS']
for sc in scenarios:
    ts=ti**1.2 if sc=='CAR1' else ti.astype(float)
    sd=np.sqrt(x) if sc=='varFixed' else x**.35 if sc in ('varPower','varPower_AR1') else np.where(g%2==0,1.,1.8) if sc=='varIdent' else np.exp(.075*x) if sc=='varExp' else .4+x**.35 if sc=='varConstPower' else np.ones(n)
    rho=.45 if sc in ('AR1','CAR1','varPower_AR1') else .2 if sc=='CS' else 0.
    C=np.eye(n)
    if rho:
        for k in range(4):
            i=np.where(g==k)[0]; dt=np.abs(ts[i,None]-ts[None,i]); C[np.ix_(i,i)]=np.where(dt==0,1,rho) if sc=='CS' else rho**dt
    S=C*np.outer(sd,sd); L=cholesky(S,lower=True); P=np.linalg.inv(S)
    for rep in range(20):
        y=mean(x,truth)+sigma*L@rng.normal(size=n)
        b,r,w,J,JW,V,s2,ok=fit_known(x,y,S)
        # Independently minimize a scalar profiled objective in Km; amplitude via GLS.
        def prof(logk,ret=False):
            k=np.exp(logk); u=x/(k+x); a=(u@P@y)/(u@P@u); e=y-a*u
            return (np.array([a,k]),e@P@e) if ret else e@P@e
        q=minimize_scalar(prof,bounds=(np.log(.1),np.log(40)),method='bounded',options={'xatol':1e-12}); bv,rss=prof(q.x,True)
        W2=np.linalg.inv(J.T@P@J)*s2
        ll=-n/2*(1+np.log(2*np.pi*(w@w/n)))-np.log(np.diag(L)).sum()
        ll2=-n/2*(1+np.log(2*np.pi*(r@P@r/n)))-np.linalg.slogdet(S)[1]/2
        case=f'{sc}_{rep+1}'; ck(case,'weighted RSS',w@w,r@P@r);ck(case,'profile coefficients',b,bv,2e-6);ck(case,'conditional covariance',V,W2);ck(case,'Gaussian profile loglik',ll,ll2)
        score=float(np.linalg.norm(JW.T@w)/max(1,np.linalg.norm(JW)*np.linalg.norm(w)))
        se=np.sqrt(np.diag(V)); crit=t.ppf(.975,n-2); cover=np.abs(b-truth)<=crit*se
        rows.append(dict(scenario=sc,replicate=rep+1,success=bool(ok),Vmax=b[0],Km=b[1],sigma_residual=np.sqrt(s2),rss=w@w,logLik=ll,score=score,se_Vmax=se[0],se_Km=se[1],cover_Vmax=bool(cover[0]),cover_Km=bool(cover[1])))
        if rep==0:
            for i in range(n): fixtures.append(dict(scenario=sc,row=i+1,x=x[i],group=g[i]+1,time=ts[i],sd_relative=sd[i],y=y[i]))
            # Check first-order prediction standard errors on held-out points.
            xx=np.array([2.,6.,10.]); jj=jac(xx,b); ck(case,'mean prediction variance',np.einsum('ij,jk,ik->i',jj,V,jj),np.diag(jj@W2@jj.T))
    # Independent estimation of covariance shapes by joint ML for combined case only.
    if sc=='varPower_AR1':
        for rep in range(20):
            y=mean(x,truth)+sigma*L@rng.normal(size=n)
            def nll(z):
                b=np.exp(z[:2]); power=z[2]; ar=z[3]; ss=x**power
                cc=block_diag(*[ar**np.abs(ti[:12,None]-ti[None,:12]) for _ in range(4)])
                A=cholesky(cc*np.outer(ss,ss),lower=True); e=solve_triangular(A,y-mean(x,b),lower=True); rss=e@e
                return n/2*(1+np.log(2*np.pi*rss/n))+np.log(np.diag(A)).sum()
            q=minimize(nll,[np.log(8),np.log(2.5),.1,.2],method='L-BFGS-B',bounds=[(0,5),(-4,4),(-1,1),(-.85,.85)],options={'maxiter':500,'ftol':1e-12})
            est.append(dict(replicate=rep+1,success=q.success,Vmax=np.exp(q.x[0]),Km=np.exp(q.x[1]),power=q.x[2],rho=q.x[3],logLik=-q.fun,boundary=bool(abs(q.x[2])>.999 or abs(q.x[3])>.849)))
df=pd.DataFrame(rows); df.to_csv(out/'07A_reference_attempts.csv',index=False)
pd.DataFrame(checks).to_csv(out/'07A_reference_checks.csv',index=False)
pd.DataFrame(fixtures).to_csv(out/'07A_reference_data.csv',index=False)
pd.DataFrame(est).to_csv(out/'07A_estimated_shape_attempts.csv',index=False)
summ=df.groupby('scenario',sort=False).agg(attempts=('success','size'),accepted=('success','sum'),mean_Vmax=('Vmax','mean'),mean_Km=('Km','mean'),mean_se_Vmax=('se_Vmax','mean'),mean_se_Km=('se_Km','mean'),coverage_Vmax=('cover_Vmax','mean'),coverage_Km=('cover_Km','mean'),max_score=('score','max')).reset_index()
summ.to_csv(out/'07A_reference_summary.csv',index=False)
print(summ.to_string(index=False)); print(pd.DataFrame(est).to_string(index=False));print('checks',len(checks),'PASS',sum(c['status']=='PASS' for c in checks));assert all(c['status']=='PASS' for c in checks)
