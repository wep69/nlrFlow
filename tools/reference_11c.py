"""Independent SciPy reference; does not execute the R package."""
from pathlib import Path
import csv
import numpy as np
from scipy.optimize import least_squares
from scipy.stats import t
root=Path(__file__).resolve().parents[1]/'inst/metadata/validation_11C'
root.mkdir(parents=True,exist_ok=True)
checks=[]; results=[]
def ck(name, a, b, rtol=1e-7, atol=1e-9):
    ok=bool(np.allclose(a,b,rtol=rtol,atol=atol)); checks.append((name,'PASS' if ok else 'FAIL')); assert ok,name
x=np.array([2.,5.,8.,11.]); dx=np.diff(x)
# Independent linear operators: point, composite trapezoid, secant.
T=np.zeros((1,len(x))); T[0,:-1]+=dx/2; T[0,1:]+=dx/2
D=np.diff(np.eye(len(x)),axis=0)/dx[:,None]
M=np.vstack([np.eye(len(x)),T,D]); P=np.vstack([np.eye(len(x)),T])
for name,shape,deriv,init in [
    ('saturating',lambda x,b:x/(b+x),lambda x,b:-x/(b+x)**2,[7,1,1.5]),
    ('growth',lambda x,b:1-np.exp(-b*x),lambda x,b:x*np.exp(-b*x),[7,1,.15]),
    ('decay',lambda x,b:np.exp(-b*x),lambda x,b:-x*np.exp(-b*x),[7,1,.08])]:
    xx=np.tile(np.arange(1.,13.),15); tr=np.repeat(np.tile(np.arange(3.),5),12)
    true=np.array([8.,2.,2. if name=='saturating' else .2])
    def pred(p,x,g):return (p[0]+p[1]*g)*shape(x,p[2])
    def jac(p,x,g):return np.column_stack([shape(x,p[2]),g*shape(x,p[2]),(p[0]+p[1]*g)*deriv(x,p[2])])
    y=pred(true,xx,tr)+.03*np.sin(np.arange(1,len(xx)+1))
    fit=least_squares(lambda p:pred(p,xx,tr)-y,init,jac=lambda p:jac(p,xx,tr),gtol=1e-12,xtol=1e-12,ftol=1e-12)
    ck(name+' optimizer',fit.success,True)
    b=fit.x; df=len(y)-len(b); V=np.linalg.inv(fit.jac.T@fit.jac)*(fit.fun@fit.fun)/df
    for mode,L in [('difference',M),('ratio',P)]:
        def calc(p):
            r=L@pred(p,x,0); a=[L@pred(p,x,g) for g in [1,2]]
            return np.concatenate([v-r if mode=='difference' else np.log(v)-np.log(r) for v in a])
        r=L@pred(b,x,0); R=L@jac(b,x,0); A=[L@pred(b,x,g) for g in [1,2]]; G=[L@jac(b,x,g) for g in [1,2]]
        J=np.vstack([g-R if mode=='difference' else g/a[:,None]-R/r[:,None] for a,g in zip(A,G)])
        num=np.column_stack([(calc(b+np.eye(3)[i]*1e-5)-calc(b-np.eye(3)[i]*1e-5))/2e-5 for i in range(3)])
        ck(name+mode+' chain rule',J,num,rtol=2e-6,atol=2e-8)
        est=calc(b); C=J@V@J.T; se=np.sqrt(np.diag(C)); cn=num@V@num.T
        ck(name+mode+' covariance',C,cn,rtol=2e-5,atol=1e-9)
        ck(name+mode+' symmetry',C,C.T)
        ck(name+mode+' rank bound',np.linalg.matrix_rank(C,tol=1e-10)<=3,True)
        ck(name+mode+' PSD',np.min(np.linalg.eigvalsh(C))>=-1e-12,True)
        pp=2*t.sf(abs(est/se),df); m=len(pp); order=np.argsort(pp); adj=np.empty(m); adj[order]=np.minimum(1,np.maximum.accumulate(pp[order]*np.arange(m,0,-1)))
        ck(name+mode+' Holm monotone',np.all(np.diff(adj[order])>=0),True)
        ck(name+mode+' adjusted >= raw',np.all(adj>=pp),True)
        crit=t.ppf(.975,df); bc=t.ppf(1-.05/(2*m),df)
        lo=est-crit*se; hi=est+crit*se; blo=est-bc*se; bhi=est+bc*se
        ck(name+mode+' Bonferroni contains pointwise',np.all((blo<=lo)&(bhi>=hi)),True)
        if mode=='ratio':
            expected=np.repeat([(b[0]+b[1]*g)/b[0] for g in [1,2]],len(P))
            ck(name+' ratio cancellation',np.exp(est),expected)
            ck(name+' positive bounds',np.all(np.exp(blo)>0),True)
            ck(name+' ratio null',np.exp(0),1)
            est,lo,hi,blo,bhi=map(np.exp,(est,lo,hi,blo,bhi))
        else:
            expected=b[1]*shape(x,b[2]); ck(name+' direct differences',est[:len(x)],expected)
            ck(name+' area',est[len(x)],sum(dx*(expected[:-1]+expected[1:])/2))
            ck(name+' secants',est[len(x)+1:len(M)],np.diff(expected)/dx)
        for i in range(m):results.append((name,mode,i+1,est[i],se[i],lo[i],hi[i],blo[i],bhi[i],pp[i],adj[i]))
    # Pairwise covariance is not the sum of independent-fit covariances.
    Ja=jac(b,x,1); Jr=jac(b,x,0); full=(Ja-Jr)@V@(Ja-Jr).T
    ck(name+' shared covariance identity',full,Ja@V@Ja.T+Jr@V@Jr.T-Ja@V@Jr.T-Jr@V@Ja.T)
    ck(name+' independence not equivalent',np.max(np.abs(full-(Ja@V@Ja.T+Jr@V@Jr.T)))>1e-9,True)
# Fixed design support: global bounds alone are insufficient.
obs={0:np.arange(1,13),1:np.arange(5,13)}
for tag,grid,expect in [('overlap',[5,8],True),('outside_group',[2,8],False),('outside_all',[0,13],False)]:
    ck(tag,all(min(grid)>=min(v) and max(grid)<=max(v) for v in obs.values()),expect)
for filename,header,data in [('11C_reference_checks.csv',['check','status'],checks),('11C_reference_results.csv',['scenario','scale','row','estimate','analysis_se','lower','upper','bonferroni_lower','bonferroni_upper','p','holm_p'],results)]:
    with (root/filename).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(data)
print(f'{len(checks)}/{len(checks)} checks; {len(results)} contrast rows')
for name in ['saturating','growth','decay']:
    q=[r for r in results if r[0]==name and r[2]==5]; print(name,[(r[1],r[3],r[5],r[6]) for r in q])
