#!/usr/bin/env python3
"""Capstone references: independent Python comparisons, not native R/Julia runs."""
from pathlib import Path
import csv, sys, itertools
import numpy as np
from scipy.integrate import solve_ivp, quad
from scipy.linalg import expm
from scipy.stats import t as student_t
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12G_R3'
out.mkdir(parents=True,exist_ok=True)
checks=[]
def ck(v,label,a,b,tol=1e-8):
    a,b=float(a),float(b)
    checks.append((v,label,a,b,tol,'PASS' if np.isclose(a,b,atol=tol,rtol=tol) else 'FAIL'))
# v20: analytic compartment formula versus independent matrix exponential.
for a,b in [(.2,.4),(.2,.2),(.2,.200000001)]:
    A=np.array([[-a,0,0],[a,-b,0],[0,b,0]])
    for day in [1,5,10,30]:
        F=80*np.exp(-a*day)
        S=20*np.exp(-b*day)+(80*a*day*np.exp(-a*day) if a==b else 80*a*np.exp(-a*day)*(-np.expm1(-(b-a)*day))/(b-a))
        expected=expm(A*day)@np.array([80,20,0])
        for state,actual,exp in zip('FSP',[F,S,100-F-S],expected):ck('v20',f'{a},{b},day {day},pool {state}',actual,exp)
ck('v20','combined removal',40*np.exp(-np.log(2)/4*4),20)
ck('v20','loss accounting',quad(lambda x:np.log(2)/16*40*np.exp(-np.log(2)*x/4),0,4)[0],5)
ck('v20','half life',np.exp(-.4*np.log(2)/.4),.5)
# v31: piecewise affine propagation versus adaptive integration.
for name,forcing in [('conditional',[1,.25,.8]),('forecast',[1,.25,.5])]:
    B=10; reference=10
    for i,u in enumerate(forcing):
        B=B*np.exp(-.2)+80*u*(-np.expm1(-.2))
        reference=solve_ivp(lambda t,x:8*u-.1*x,(0,2),[reference],rtol=1e-12,atol=1e-13).y[0,-1]
        ck('v31',f'{name} interval {i+1}',B,reference)
    if name=='conditional':conditional=B
    else:forecast=B
ck('v31','forcing forecast difference',forecast-conditional,-24*(-np.expm1(-.2)))
ck('v31','observation-weighted baseline',np.mean([1]*10+[5]*2),20/12)
ck('v31','observation-weighted neural',np.mean([2]*10+[1]*2),22/12)
ck('v31','unit-weighted baseline',np.mean([1,5]),3)
ck('v31','unit-weighted neural',np.mean([2,1]),1.5)
# v32: relaxation and instantaneous gross rate, uncertainty algebra.
for day in [0,1,2,4,8]:
    z=1-.8*np.exp(-day/2)
    num=solve_ivp(lambda t,x:(1-x)/2,(0,day),[.2],rtol=1e-12,atol=1e-13).y[0,-1]
    ck('v32',f'adaptation day {day}',z,num)
    ck('v32',f'gross gap day {day}',.2*20*(1-20/100)*(1-num),2.56*np.exp(-day/2))
ck('v32','decomposition variance',np.array([1,-1])@np.diag([.03**2,.02**2])@np.array([1,-1]),.0013)
# v33: weighted storage and uncertainty as a linear contrast.
dz=np.array([.1,.2,.3]);old=np.array([.18,.22,.25]);new=np.array([.28,.25,.26])
ck('v33','initial storage',1000*dz@old,137);ck('v33','final storage',1000*dz@new,156)
ck('v33','storage change',1000*dz@(new-old),19);ck('v33','unweighted change',600*np.mean(new-old),28)
ck('v33','budget discrepancy',1000*dz@(new-old)-25+4,-2)
weights=np.r_[-1000*dz,1000*dz,-1,1];V=np.diag([.01**2]*6+[1,.5**2])
ck('v33','variance linear contrast',weights@V@weights,29.25)
ck('v33','residual pooled mse',np.mean(np.r_[np.repeat(.001,95),np.repeat(.1,5)]**2),.00050095)
ck('v33','residual front mse',np.mean(np.repeat(.1,5)**2),.01)
# v34: independent integration of coupled relaxation states and periodic cycles.
def relax(t,x0,target,tau):return target+(x0-target)*np.exp(-t/tau)
for day in [2,5,10,20,40]:
    g,b=relax(day,.05,.30,10),relax(day,.2,1,2)
    num=solve_ivp(lambda t,x:[(.30-x[0])/10,(1-x[1])/2],(0,day),[.05,.2],rtol=1e-12,atol=1e-13).y[:,-1]
    ck('v34',f'conductance {day}',g,num[0]);ck('v34',f'activation {day}',b,num[1]);ck('v34',f'assimilation {day}',30*b*g/(g+.1)-2,30*num[1]*num[0]/(num[0]+.1)-2)
for d in [1,5]:
    a=np.exp(-d/2);start=(.2*(1-a)+a*(1-a))/(1-a*a)
    end=relax(d,start,1,2)
    ck('v34',f'periodic fixed point {d}',relax(d,end,.2,2),start)
    ck('v34',f'period mean {d}',(quad(lambda t:relax(t,start,1,2),0,d)[0]+quad(lambda t:relax(t,end,.2,2),0,d)[0])/(2*d),.6)
ck('v34','carbon conversion',12*600*12/1e6,.0864)
for target in [.30,.35]:
    tau=-5/np.log((target-.2)/(target-.1));ck('v34',f'relaxation inversion {target}',relax(5,.1,target,tau),.2)
# v35: derive stock via explicit kg/ha conversion and verify budgets.
coef=np.array([1300,1450])*np.array([.15,.25])*.01
init=coef*np.array([30,12]);end=coef*np.array([18,15]);
for k,a,b in zip(['upper initial','lower initial','upper final','lower final'],np.r_[init,end],[58.5,43.5,35.1,54.375]):ck('v35',k,a,b)
ck('v35','initial total',sum(init),102);ck('v35','final total',sum(end),89.475)
res=sum(end-init)-(25-24-5);ck('v35','residual',res,-8.525)
for i,(m,g,h) in enumerate([(0,8.525,0),(4,5,7.525),(10,12,6.525)]):ck('v35',f'compatible budget {i+1}',m-g-h,res)
ck('v35','stock contrast variance',np.r_[-coef,coef]@np.diag([4]*4)@np.r_[-coef,coef],135.545)
ck('v35','cumulative flux',quad(lambda t:np.interp(t,[0,2,6],[0,3,1]),0,6,points=[2])[0],11)
# v36: two symbolic laws and reintegration under constant water.
for w in [0,.25,.5,.75,1]:
    x=-.1*40*(1-w);y=-4*.1*40*w*(1-w)
    ck('v36',f'correction difference {w}',x-y,.1*40*(1-w)*(4*w-1))
    for rate in [.08-.1*(1-w),.08-4*.1*w*(1-w)]:
        num=solve_ivp(lambda t,x:rate*x,(0,10),[20],rtol=1e-12,atol=1e-13).y[0,-1]
        ck('v36',f'candidate trajectory {w},{rate}',num,20*np.exp(10*rate))
# v37: independent-unit and policy diagnostics.
base=np.array([2,3,4,5,6]);hybrid=np.array([1,2,3,np.nan,np.nan]);ok=np.isfinite(hybrid)
ck('v37','paired gain',1-np.mean(hybrid[ok])/np.mean(base[ok]),1/3)
ck('v37','availability',np.mean(ok),.6);ck('v37','composite',np.where(ok,hybrid,10).mean(),5.2);ck('v37','fallback',np.where(ok,hybrid,base).mean(),3.4)
for i,(x,rmse,defect) in enumerate([([25,75],5,0),([20,70],np.sqrt(50),-10),([18,82],2,0),([0,100],20,0)]):
    ck('v37',f'candidate {i+1} RMSE',np.linalg.norm(np.array(x)-[20,80])/np.sqrt(2),rmse);ck('v37',f'candidate {i+1} balance',sum(x)-100,defect)
ck('v37','midpoint nonnegativity',1-2*np.sin(np.pi/2)**2,-1)
b=np.array([2,4,8]);h=np.array([1,3,6]);ck('v37','absolute gain',np.mean(b-h),4/3);ck('v37','relative aggregate gain',1-np.mean(h)/np.mean(b),2/7);ck('v37','mean relative gain',np.mean(1-h/b),1/3)
# v38: exact two-row determinant and target prediction variance by interpolation weights.
def j(t,K=100,r=.2):
    t=np.asarray(t);return np.stack((K*(-np.expm1(-r*t)),K*r*t*np.exp(-r*t)),axis=-1)
pairs=list(itertools.combinations([1,3,5,10,20],2));D=[];cvar=[]
for a,b in pairs:
    J=j([a,b]);M=J.T@J/25;area=J[0,0]*J[1,1]-J[0,1]*J[1,0]
    d=np.linalg.det(M);v=j(8)@np.linalg.solve(M,j(8));w=np.linalg.solve(J.T,j(8))
    ck('v38',f'D determinant {a},{b}',d,area**2/625);ck('v38',f'target variance {a},{b}',v,25*w@w)
    D.append(d);cvar.append(v)
for rate in [.08,.2,.5]:
    ck('v38',f'peak sensitivity {rate}',(1/rate)*np.exp(-rate/rate),1/(rate*np.e))
V=np.array([[25,20],[20,25]])
for w,expected in [(np.array([1,-1]),10),(np.array([.5,.5]),22.5)]:ck('v38',f'paired contrast {w}',w@V@w,expected)
alloc=np.array([16/i+64/(12-i) for i in range(1,12)]);ck('v38','optimal integer allocation',np.argmin(alloc)+1,4);ck('v38','minimum variance',min(alloc),12)
# v39: discrete path versus balance using separate inflow/removal accounting.
def path(u,p=None,W=12):
    p=[0]*len(u) if p is None else p; storage=[];closures=[];dr=[];un=[]
    for a,b in zip(u,p):
        start=W; supply=W+a+b; use=min(supply,5); surplus=supply-use; W=min(surplus,20)
        dr.append(surplus-W);un.append(5-use);storage.append(W);closures.append(W-start-a-b+use+dr[-1])
    return np.array(storage),np.array(closures),np.array(dr),np.array(un)
def loss(x):return sum(np.maximum(8-x,0)**2)
for u,expected,score in [([8,4,0,0],[15,14,9,4],16),([0,0,4,8],[7,2,1,4],102)]:
    z,closure,_,_=path(u)
    for i,(x,y) in enumerate(zip(z,expected)):ck('v39',f'{u},day {i+1}',x,y)
    ck('v39',f'{u} loss',loss(z),score)
feasible=[u for u in itertools.product([0,4,8],repeat=4) if sum(u)<=12]
J=[];wet=[];closure=[]
for u in feasible:
    x,c,_,_=path(u);y,cy,_,_=path(u,[0,10,0,0]);J.append(loss(x));wet.append(loss(y));closure.extend(np.r_[c,cy])
ck('v39','budget-feasible schedules',len(feasible),31);ck('v39','global balance closure',max(abs(np.array(closure))),0);ck('v39','dry optimum',min(J),16)
# independent literal path formulation for all feasible schedules to cross-check scores.
for u,d,w in zip(feasible,J,wet):
    for p,expected in [([0]*4,d),([0,10,0,0],w)]:
        z=[];W=12
        for a,b in zip(u,p):W=max(0,min(20,W+a+b-5));z.append(W)
        ck('v39',f'clipped path loss {u},{p[1]}',loss(np.array(z)),expected)
ck('v39','fertigation kg/ha',4*10000*50/1e6,2)
ck('v39','same nitrogen alternative',8*10000*25/1e6,2)
x,_,dr,un=path([8],W=19);ck('v39','overflow',dr[0],2);ck('v39','overflow final storage',x[0],20);ck('v39','unmet demand',un[0],0)
# v40: statistical lower bound and prospective discrimination.
gains=np.array([.7,1.1,.4,.9,.8,.5,1,.6]);mean=np.mean(gains);se=np.std(gains,ddof=1)/np.sqrt(8)
ck('v40','mean gain',mean,.75);ck('v40','one-sided lower bound',mean-student_t.ppf(.95,7)*se,.5859246798525569)
ck('v40','threshold passed',(mean-student_t.ppf(.95,7)*se)>.5,1)
for d,c,expected in [(4,1,4),(6,3,3)]:ck('v40',f'separation per cost {d}',(d/2)**2/c,expected)
with (out/'reference_checks.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.writer(f);w.writerow(['vignette','check','actual','expected','tolerance','status']);w.writerows(checks)
print(f'{sum(r[-1]=="PASS" for r in checks)}/{len(checks)} independent checks. Native R/Julia NOT RUN.')
if any(r[-1]!='PASS' for r in checks):
    print([r for r in checks if r[-1]!='PASS']);sys.exit(1)
