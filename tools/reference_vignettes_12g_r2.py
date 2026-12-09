#!/usr/bin/env python3
"""Independent teaching references, not execution of R or Julia or package estimators."""
import csv,sys,itertools
from pathlib import Path
import numpy as np
from scipy.integrate import solve_ivp,quad
from scipy.optimize import linprog,minimize_scalar
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12G_R2'
out.mkdir(parents=True,exist_ok=True)
checks=[]
def ck(v,label,actual,expected,tol=1e-8):
    a,b=float(actual),float(expected)
    checks.append((v,label,a,b,tol,'PASS' if np.isclose(a,b,rtol=tol,atol=tol) else 'FAIL'))
# v20: compare Euler, backward Euler, direct/adjoint gradient and numerical solutions.
for j,a,b in zip(range(4),[10,-20,40,-80],[10,2.5,.625,.15625]):
    ck('v20',f'explicit step {j}',10*(-2)**j,a)
    ck('v20',f'implicit step {j}',10/4**j,b)
X0,k,T,target=10,.3,4,2
X=X0*np.exp(-k*T)
loss=lambda r:.5*(X0*np.exp(-r*T)-target)**2
direct=(X-target)*(-T*X)
adjoint=quad(lambda t:-(X-target)*np.exp(-k*(T-t))*X0*np.exp(-k*t),0,T)[0]
ck('v20','direct versus adjoint',direct,adjoint)
fd=(loss(k+1e-5)-loss(k-1e-5))/2e-5
ck('v20','direct versus finite difference',direct,fd,1e-6)
ck('v20','R absolute finite difference tolerance',abs(direct-fd)<1e-6,1)
pre=10*np.exp(-.4); post=pre+5
sol=solve_ivp(lambda t,x:-.2*x,(2,5),[post],rtol=1e-12,atol=1e-13)
ck('v20','pulse day five',sol.y[0,-1],post*np.exp(-.6))
h=np.array([.5,.25,.125,.0625]); z=-.7*h; exact=np.exp(-1.4)
e=abs((1+z)**(2/h)-exact); r=abs((1+z+z*z/2+z**3/6+z**4/24)**(2/h)-exact)
ck('v20','Euler refinement',np.all(np.diff(e)<0),1);ck('v20','RK4 refinement',np.all(np.diff(r)<0),1)
ck('v20','RK4 finer than Euler',np.all(r<e),1)
t=np.array([0,1,3,6]); y=np.array([10,8,5.4,3])
for k in [.05,.2,.6]:
    w=np.exp(-k*t); a=y@w/(w@w); fit=np.linalg.lstsq(w[:,None],y,rcond=None)[0][0]
    ck('v20',f'projected amplitude {k}',a,fit)
# v31: physical scale, hidden state conservation and weighting.
for t in [0,5,10,20]:
    ck('v31',f'physical scaling day {t}',40-30*np.exp(-.1*t),100*(.4-.3*np.exp(-t/10)))
for C0 in [2,8]:
    ans=solve_ivp(lambda t,z:[-.4*z[0],.4*z[0]],(0,2),[C0,5],rtol=1e-12,atol=1e-13).y[:,-1]
    ck('v31',f'hidden biomass {C0}',ans[1],5+C0*(-np.expm1(-.8)))
    ck('v31',f'hidden conservation {C0}',sum(ans),5+C0)
ck('v31','state weighted MSE',np.mean([np.mean((np.array([3,4])/10)**2),np.mean((np.arange(1,5)*.01/.1)**2)]),.1)
ck('v31','pooled normalized MSE',np.mean(np.r_[np.array([3,4])/10,np.arange(1,5)*.01/.1]**2),.55/6)
ck('v31','long horizon amplification',1.02**50>.98**50,1)
# v32: decomposition equivalence and ablation.
for t in [0,2,5,10]:
    f=lambda r,c:2/(r-c)+(3-2/(r-c))*np.exp(-(r-c)*t)
    ck('v32',f'ridge at {t}',f(.3,.1),f(.5,.3))
ck('v32','signed correction',quad(lambda t:2,0,5)[0],10)
base=solve_ivp(lambda t,z:1-.2*z,(0,5),[3],rtol=1e-12,atol=1e-13).y[0,-1]
hyb=solve_ivp(lambda t,z:3-.2*z,(0,5),[3],rtol=1e-12,atol=1e-13).y[0,-1]
ck('v32','ablation',hyb-base,10*(-np.expm1(-1)))
B=np.array([2,4,7,9]); J=np.c_[-B,B]; ck('v32','confounded rank',np.linalg.matrix_rank(J),1);ck('v32','rank with assay',np.linalg.matrix_rank(np.vstack([J,[1,0]])),2)
ck('v32','intermediate stress',-4*(1-.75),-1)
# v33: retention inverse and finite volume.
a,n=2,1.6;m=1-1/n; h=np.array([-2,-1,-.2,-.01]); Se=(1+(a*abs(h))**n)**(-m)
back=-(Se**(-1/m)-1)**(1/n)/a
for i in range(len(h)):ck('v33',f'head inverse {i}',back[i],h[i])
K=.12*np.sqrt(Se)*(1-(1-Se**(1/m))**m)**2
ck('v33','K monotonic',np.all(np.diff(K)>0),1)
dz=np.array([.1,.2]);old=np.array([.25,.30]);q=np.array([.012,.004,.002]);s=np.array([.01,.005]);new=old+(q[:-1]-q[1:])/dz-s
ck('v33','cell 1',new[0],.32);ck('v33','cell 2',new[1],.305)
ck('v33','before storage',old@dz,.085);ck('v33','after storage',new@dz,.093)
ck('v33','water closure',(new-old)@dz,q[0]-q[-1]-dz@s)
ck('v33','collocation MSE',np.mean(np.r_[np.zeros(99),1]**2),.01)
ck('v33','boundary expected',2*(15-5),20);ck('v33','boundary defect',17-20,-3)
# v34: carbon, exact light response and two-filter cascade.
ck('v34','moles',12*.15*8*3600*1e-6,.05184)
ck('v34','carbon grams',.05184*12.011,.62265024)
A=lambda t:10-8*np.exp(-t/5)
ck('v34','induction integral',quad(A,0,10)[0],100-40*(-np.expm1(-2)))
ck('v34','induction endpoint',solve_ivp(lambda t,z:(10-z)/5,(0,10),[2],rtol=1e-12,atol=1e-13).y[0,-1],A(10))
for t in [0,1,3,10,20]:
    formula=1-(5*np.exp(-t/5)-2*np.exp(-t/2))/3
    if t==0: ans=0
    else: ans=solve_ivp(lambda t,z:[(1-z[0])/5,(z[0]-z[1])/2],(0,t),[0,0],rtol=1e-12,atol=1e-13).y[1,-1]
    ck('v34',f'cascade reference {t}',ans,formula)
# v35: material budget and variance.
ck('v35','upper layer',.01*.2*1300*15,39);ck('v35','lower layer',.01*.3*1500*8,36)
for m,l in [(8,4),(4,0),(6,2)]:ck('v35',f'compatible budget {m} {l}',20+m-15-4-l,5)
ck('v35','budget discrepancy',55-50-(20+8-15-4),-4)
ck('v35','signed cancellation',3*2-2*3,0);ck('v35','magnitude',3*2+2*3,12)
a=np.array([1,-1,-1,1,1]); V=np.diag(np.array([2,1,3,2,1])**2);ck('v35','budget variance',a@V@a,19)
# v36: local agreement, dynamic reintegration and scaling.
B=np.array([8,10,12,30]); c1=-.2*B;c2=c1+.05*(B-10)**2
ck('v36','agreement at center',c1[1],c2[1]);ck('v36','positive extrapolation',c2[-1],14)
for t in [1,5,20,100]:
    for r in [.3,.25]:
        actual=solve_ivp(lambda t,z:2-r*z,(0,t),[1],rtol=1e-11,atol=1e-12).y[0,-1]
        ck('v36',f'reintegration {t} {r}',actual,2/r+(1-2/r)*np.exp(-r*t))
for T in [20,25,30]:ck('v36',f'unscale {T}',-1-2*((T-25)/5)**2,-1-(2/25)*(T-25)**2)
# v37: matched metrics and seed statistics.
ck('v37','baseline all RMSE',np.sqrt(np.mean(np.array([2,3,4])**2)),np.sqrt(29/3))
ck('v37','baseline matched RMSE',np.sqrt(np.mean(np.array([2,3])**2)),np.sqrt(13/2))
ck('v37','hybrid matched RMSE',np.sqrt(np.mean(np.array([1,2])**2)),np.sqrt(5/2))
ck('v37','success fraction',3/5,.6);ck('v37','seed SD',np.std([20,22,25],ddof=1),np.sqrt(19/3))
ck('v37','matched completeness',2/3,np.mean(np.isfinite([1,2,np.nan])))
# v38: information determinants and correlated design.
A,k=10,.2
S=lambda t:np.c_[np.exp(-k*np.asarray(t)),-A*np.asarray(t)*np.exp(-k*np.asarray(t))]
for a,b in itertools.combinations([0,1,3,5,10],2):
    M=S([a,b]); I=M.T@M
    ck('v38',f'determinant {a} {b}',np.linalg.det(I),A*A*(b-a)**2*np.exp(-2*k*(a+b)))
    cs=S([8])[0]; w=np.linalg.solve(M.T,cs)
    ck('v38',f'harvest variance {a} {b}',cs@np.linalg.solve(I,cs),w@w)
opt=minimize_scalar(lambda t:-A*A*t*t*np.exp(-2*k*t),bounds=(.001,20),method='bounded')
ck('v38','continuous second time',opt.x,5,1e-6)
V=np.array([[1,.8],[.8,1]]);mu=np.ones(2); d=np.array([-1,1]);ck('v38','correlated common mean',mu@np.linalg.solve(V,mu),2/1.8);ck('v38','correlated difference',d@V@d,.4)
# v39: budgeted control and path constraint checked against LP.
start=np.array([0,2,4]); end=start+2; dur=end-start; k=.3; gain=np.exp(-k*(6-end))*(-np.expm1(-k*dur))/k
lp=linprog(-gain,A_ub=[dur],b_ub=[3],bounds=[(0,1)]*3,method='highs');assert lp.success
ck('v39','budgeted LP',-lp.fun,gain@np.array([0,.5,1]));ck('v39','budgeted exposure',dur@lp.x,3)
ck('v39','storage mm',1000*.4*(.24-.18),24);ck('v39','applied mm',24/.8,30)
for p,a,b in [(.5,85,87.5),(.9,97,89.5)]:
    ck('v39',f'A expected {p}',p*100+(1-p)*70,a);ck('v39',f'B expected {p}',p*90+(1-p)*85,b)
g=-np.expm1(-1); gain=np.array([np.exp(-1)*g,g]); u=np.array([.3/g,1-.3/g])
lp=linprog(-gain,A_ub=[[1,1],[-g,0]],b_ub=[1,-.3],bounds=[(0,1)]*2,method='highs');assert lp.success
ck('v39','path constrained LP',-lp.fun,gain@u);ck('v39','first stock',g*u[0],.3)
# v40: paired gains and scientific gates.
rmse=np.array([4,2.8,3.1]); defect=np.array([.02,.12,.03]); eligible=(defect<=.05)&(1-rmse/4>=.15)
ck('v40','eligible count',sum(eligible),1);ck('v40','hybrid eligible',eligible[2],1);ck('v40','flexible rejected',eligible[1],0)
sep=((np.array([8,12,16])-np.array([9,15,17]))/np.array([1,2,.5]))**2
for i,b in enumerate([1,2.25,4]):ck('v40',f'separation {i+1}',sep[i],b)
ck('v40','paired gains',np.mean(np.array([5,4,6])-np.array([3,4,2])),2)
with (out/'reference_checks.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['vignette','check','actual','expected','tolerance','status']);w.writerows(checks)
print(f'{sum(r[-1]=="PASS" for r in checks)}/{len(checks)} independent checks. Native R/Julia NOT RUN.')
if any(r[-1]!='PASS' for r in checks):
    print([r for r in checks if r[-1]!='PASS']);sys.exit(1)
