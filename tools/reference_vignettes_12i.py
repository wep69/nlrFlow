#!/usr/bin/env python3
"""Independent reference calculations for the English integrative tutorial.
Does not execute R, evaluate the package or train SciML models."""
from pathlib import Path
import csv, math
import numpy as np
from scipy.integrate import solve_ivp, quad
from scipy.optimize import brentq, minimize_scalar
from scipy.special import expit
from scipy.stats import norm
out=Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12I';out.mkdir(parents=True,exist_ok=True)
rows=[]
def ck(section,label,actual,expected,atol=1e-9,rtol=1e-9):
    passed=bool(np.isclose(actual,expected,atol=atol,rtol=rtol));rows.append((section,label,float(actual),float(expected),'PASS' if passed else 'FAIL'))
# All quantities are from stipulated teaching scenarios.
logistic=lambda t:20*expit((t-12)/3)
ck(2,'midpoint',logistic(12),10)
ck(2,'15 g threshold root',brentq(lambda t:logistic(t)-15,0,30),12+3*math.log(3))
ck(2,'threshold rounded',round(12+3*math.log(3),2),15.30)
ck(2,'central derivative at midpoint',(logistic(12+1e-4)-logistic(12-1e-4))/2e-4,20/12,atol=1e-8)
for t in [0,6,12,18,30]:ck(2,f'days vs hours {t}',logistic(t),20*expit((24*t-24*12)/(24*3)))
ck(2,'Gompertz inflection response',20*math.exp(-math.exp(0)),20/math.e)
for x in [1,4,20]:
    f=lambda V,K: V*x/(K+x)
    ck(3,f'V sensitivity {x}',(f(12+1e-4,4)-f(12-1e-4,4))/2e-4,x/(4+x))
    ck(3,f'K sensitivity {x}',(f(12,4+1e-4)-f(12,4-1e-4))/2e-4,-12*x/(4+x)**2)
I=lambda t:4*math.sqrt(t)+.5*t
ck(4,'infiltration at 16',I(16),24)
ck(4,'infiltration derivative',(I(16+1e-4)-I(16-1e-4))/2e-4,1)
ck(4,'uniform layer storage',1000*.3*.04,12)
ck(4,'unequal layer storage',1000*np.dot([.1,.2],[.02,.05]),12)
fert=lambda x:8-5*np.exp(-.03*x)
ck(4,'zero dose yield',fert(0),3)
ck(4,'half increment response',fert(math.log(2)/.03),5.5)
net=lambda I:20*.05*I/(20+.05*I)-2
ck(4,'compensation via root',brentq(net,0,100),2*20/(.05*(20-2)))
ck(4,'compensation zero',net(2*20/(.05*(20-2))),0)
V=np.array([[1,.15],[.15,.09]]);g=np.array([1/12,-20/36]);v=g@V@g
ck(5,'delta variance',v,g[0]**2+g[1]**2*.09+2*g[0]*g[1]*.15)
ck(5,'covariance reduces variance',v<np.sum(g*g*np.diag(V)),True)
ck(5,'bootstrap success rate',160/200,.8)
ck(5,'defined dates among successes',152/160,.95)
ck(6,'within plot mean variance',np.array([.5,.5])@np.array([[4,3],[3,4]])@np.array([.5,.5]),3.5)
ck(6,'two independent plot means',3.5/2,1.75)
err=np.array([-2,1,3]);ck(6,'check loss',np.sum(err*(.25-(err<0))),2.5)
ck(7,'posterior mean',(10/4+4*12)/(1/4+4),202/17)
ck(7,'posterior variance',1/(1/4+4),4/17)
ck(8,'row-weighted RMSE',np.sqrt(np.mean(np.array([3,1,1,1])**2)),math.sqrt(3))
ck(8,'unit-weighted RMSE',np.sqrt(np.mean([9,1])),math.sqrt(5))
aw=np.exp(-.5*np.array([0,2]));aw/=aw.sum()
ck(8,'Akaike weight A',aw[0],1/(1+math.exp(-1)))
ck(8,'weights sum',aw.sum(),1)
ck(8,'calibration rank m=19',math.ceil(20*.95),19)
ck(8,'calibration rank m=9',math.ceil(10*.95),10)
X=np.array([[1,0],[1,1],[1,2]]);info=X.T@X
ck(9,'information determinant',np.linalg.det(info),6)
ck(9,'center prediction variance',np.array([1,1])@np.linalg.solve(info,[1,1]),1/3)
t=np.arange(31.);ode=solve_ivp(lambda t,y:[-.03*y[0],.03*y[0]],(0,30),[100,0],t_eval=t,rtol=1e-11,atol=1e-12)
ck(10,'adaptive solution vs analytic max error',np.max(np.abs(ode.y[0]-100*np.exp(-.03*t))),0,atol=1e-7)
ck(10,'adaptive conservation max error',np.max(np.abs(ode.y.sum(axis=0)-100)),0,atol=1e-8)
ck(10,'remaining stock at day30',round(100*math.exp(-.9),3),40.657)
ck(10,'depleted stock day30',round(100-100*math.exp(-.9),3),59.343)
ck(10,'decay sensitivity peak',minimize_scalar(lambda t:-t*100*math.exp(-.03*t),bounds=(0,80),method='bounded').x,1/.03,atol=1e-4)
ck(11,'water closure expected',50+12-4-3,55)
ck(11,'closure residual',58-55,3)
ck(11,'zero-input conditional ledger',50-4-3,43)
ck(12,'shared covariance difference',np.array([1,-1])@np.array([[.25,.2],[.2,.36]])@np.array([1,-1]),.21)
ck(12,'independent contrast variance',.25+.36,.61)
ci=.06+np.array([-1,1])*norm.ppf(.95)*.05
ck(12,'TOST CI lower rounded',round(ci[0],3),-.022)
ck(12,'TOST CI upper rounded',round(ci[1],3),.142)
ck(12,'unadjusted equivalence',np.all((ci>-.3)&(ci<.3)),True)
ck(12,'asymmetric log margins',math.log(.9)+math.log(1.1)<0,True)
margin=lambda x:300*fert(x)-8*x
xstar=math.log(45/8)/.03
ck(13,'economic stationary derivative',45*math.exp(-.03*xstar)-8,0)
ck(13,'continuous optimum independent search',minimize_scalar(lambda x:-margin(x),bounds=(0,100),method='bounded').x,xstar,atol=1e-4)
ck(13,'economic optimum rounded',round(xstar,2),57.57)
grid=np.arange(0,101,10);ck(13,'finite grid optimum',grid[np.argmax(margin(grid))],60)
kn=quad(lambda t:2,0,4)[0];nn=quad(lambda t:-1,0,4)[0];tot=kn+nn
ck(13,'known signed integral',kn,8);ck(13,'neural signed integral',nn,-4);ck(13,'total signed integral',tot,4)
ck(13,'neural absolute fraction',abs(nn)/(abs(kn)+abs(nn)),1/3)
ck(13,'cancellation',1-abs(tot)/(abs(kn)+abs(nn)),2/3)
with (out/'reference_checks.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['section','check','actual','expected','status']);w.writerows(rows)
for r in rows:
    if r[-1]=='FAIL':print('FAIL',r)
print(f"{sum(r[-1]=='PASS' for r in rows)}/{len(rows)} independent checks; native R/Julia NOT RUN")
if any(r[-1]!='PASS' for r in rows):raise SystemExit(1)
