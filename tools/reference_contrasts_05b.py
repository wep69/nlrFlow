"""Independent algebraic checks; no R package execution."""
import numpy as np
from scipy.optimize import least_squares
from scipy.stats import t,f
from statsmodels.regression.linear_model import OLS
from statsmodels.stats.multitest import multipletests
from pathlib import Path
import csv,sys
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
rows=[]; examples=[]
def check(case,kind,actual,expected,tol=1e-7):
    a=np.asarray(actual);b=np.asarray(expected);err=float(np.max(np.abs(a-b)/np.maximum(1,np.abs(b))))
    rows.append(dict(case=case,check=kind,scaled_error=err,tolerance=tol,status='PASS' if np.isfinite(err) and err<=tol else 'FAIL'))
rng=np.random.default_rng(20261207)
x=np.tile(np.linspace(1,12,12),25); tr=np.tile(np.repeat([0.,1.],6),25); groups=np.repeat(np.arange(25),12)
def mean(b,x,tr):return (b[0]+b[1]*tr)*x/(b[2]+x)
def jac(b,x,tr):return np.column_stack([x/(b[2]+x),tr*x/(b[2]+x),-(b[0]+b[1]*tr)*x/(b[2]+x)**2])
for case,w,err in [('iid',np.ones(len(x)),rng.normal(0,.15,len(x))),('weighted',1+x/4,rng.normal(0,.15,len(x))/np.sqrt(1+x/4)),('cluster',np.ones(len(x)),rng.normal(0,.08,len(x))+rng.normal(0,.2,25)[groups])]:
    y=mean([8,2,3],x,tr)+err
    b=least_squares(lambda b:np.sqrt(w)*(y-mean(b,x,tr)),[7,1,2],jac=lambda b:-np.sqrt(w)[:,None]*jac(b,x,tr),gtol=1e-12,ftol=1e-12,xtol=1e-12).x
    J=np.sqrt(w)[:,None]*jac(b,x,tr);z=np.sqrt(w)*(y-mean(b,x,tr));A=np.linalg.pinv(J);h=np.sum(J*A.T,axis=1);n,p=J.shape
    base=OLS(z,J).fit(); L=np.array([[0.,1,0],[1,0,-1]]); null=np.array([2.,5.]); delta=L@b-null
    for method in ['model','HC3','CR1']:
        if method=='model':V=A@A.T*(z@z/(n-p));ref=base;df=n-p
        elif method=='HC3':V=(A*(z/(1-h)))@(A*(z/(1-h))).T;ref=base.get_robustcov_results(cov_type='HC3',use_t=True);df=n-p
        else:
            S=np.stack([(A[:,groups==g]*z[groups==g]).sum(1) for g in np.unique(groups)])
            G=len(S);V=S.T@S*(G/(G-1))*((n-1)/(n-p));ref=base.get_robustcov_results(cov_type='cluster',groups=groups,use_correction=True,df_correction=True,use_t=True);df=G-1
        D=L@V@L.T;Dr=L@ref.cov_params()@L.T
        check(case,method+' covariance',D,Dr)
        stat=delta/np.sqrt(np.diag(D));pr=2*t.sf(abs(stat),df);Fr=delta@np.linalg.solve(Dr,delta)/len(delta);F=delta@np.linalg.solve(D,delta)/len(delta)
        check(case,method+' marginal t',stat,delta/np.sqrt(np.diag(Dr)))
        check(case,method+' joint F',F,Fr)
        check(case,method+' joint p',f.sf(F,2,df),f.sf(Fr,2,df))
        ratio=lambda b:b[0]/b[2];grad=np.array([1/b[2],0,-b[0]/b[2]**2]);step=1e-5*np.maximum(1,abs(b));I=np.eye(3)*step
        gn=np.array([(ratio(b+d)-ratio(b-d))/(2*h) for d,h in zip(I,step)])
        check(case,method+' functional gradient',gn,grad);check(case,method+' functional variance',gn@V@gn,grad@ref.cov_params()@grad)
        grid=np.array([2.,5.,10.]);Jd=jac(b,grid,np.ones(3))-jac(b,grid,np.zeros(3));d=mean(b,grid,np.ones(3))-mean(b,grid,np.zeros(3));dref=b[1]*grid/(b[2]+grid)
        check(case,method+' paired curve',d,dref);check(case,method+' paired covariance',Jd@V@Jd.T,Jd@ref.cov_params()@Jd.T)
        for i in range(2):examples.append(dict(case=case,method=method,contrast=i+1,estimate=(L@b)[i],se=np.sqrt(D[i,i]),df=df,p_value=pr[i],joint_F=F))
# Fixed p-values: manual methods against independent statsmodels implementation.
p=np.array([.02,.001,.20,.05,.02]); order=np.argsort(p); q=p[order]; m=len(p); inv=np.argsort(order)
for name,val,refname in [('holm',np.maximum.accumulate(q*np.arange(m,0,-1))[inv],'holm'),('bonferroni',p*m,'bonferroni'),('BH',np.minimum.accumulate((q*m/np.arange(1,m+1))[::-1])[::-1][inv],'fdr_bh'),('BY',np.minimum.accumulate((q*m/np.arange(1,m+1)*sum(1/np.arange(1,m+1)))[::-1])[::-1][inv],'fdr_by')]:
    check('multiplicity',name,np.minimum(val,1),multipletests(p,method=refname)[1])
for df in [10,24,297]:
    q=t.ppf(1-.05/(2*5),df);check('intervals',f'Bonferroni tail df={df}',2*5*t.sf(q,df),.05)
for name,data in [('05B_reference_checks.csv',rows),('05B_contrast_examples.csv',examples)]:
    with (out/name).open('w',newline='') as s:w=csv.DictWriter(s,fieldnames=data[0]);w.writeheader();w.writerows(data)
print(f'{sum(r["status"]=="PASS" for r in rows)}/{len(rows)} reference checks; max scaled error {max(r["scaled_error"] for r in rows):.3g}. R NOT RUN.')
assert all(r['status']=='PASS' for r in rows)
