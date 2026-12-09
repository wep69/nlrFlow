#!/usr/bin/env python3
"""Independent arithmetic for the 12H teaching examples; no R backend execution."""
from pathlib import Path
import csv, math
import numpy as np
from scipy.special import expit
from scipy.integrate import quad
from scipy.stats import t, norm
from scipy.optimize import brentq
out=Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12H'; out.mkdir(parents=True,exist_ok=True)
rows=[]
def ck(v,label,actual,expected,atol=1e-10,rtol=1e-10):
    ok=bool(np.isclose(actual,expected,atol=atol,rtol=rtol)); rows.append([v,label,float(actual),float(expected),'PASS' if ok else 'FAIL'])
def trap(x,y):return np.sum(np.diff(x)*(np.array(y)[1:]+np.array(y)[:-1])/2)
# V43: mathematical landmarks, transformations and units.
logistic=lambda x:20*expit((x-12)/3)
gomp=lambda x:20*np.exp(-np.exp(-(x-12)/3))
rich=lambda x:20*(1+np.exp(-(x-12)/3))**(-.5)
ck('V43','logistic half',logistic(12),10)
ck('V43','logistic maximum slope finite difference',(logistic(12+1e-4)-logistic(12-1e-4))/2e-4,20/12,atol=1e-8)
ck('V43','Gompertz inflection mass',gomp(12),20/math.e)
ck('V43','Gompertz half root',brentq(lambda x:gomp(x)-10,0,30),12-3*math.log(math.log(2)))
ck('V43','Richards half root',brentq(lambda x:rich(x)-10,0,30),12-3*math.log(3))
ri=12-3*math.log(2); ck('V43','Richards inflection curvature',(rich(ri+.001)-2*rich(ri)+rich(ri-.001))/.001**2,0,atol=1e-6)
for x in [0,6,12,18,24]:ck('V43',f'unit conversion day {x}',logistic(x)/1000,.020*expit((24*x-288)/72))
fert=lambda x:8-5*np.exp(-.03*x)
ck('V43','Mitscherlich zero',fert(0),3)
ck('V43','Mitscherlich half increment',fert(math.log(2)/.03),5.5)
ck('V43','Mitscherlich initial derivative', (fert(1e-5)-fert(0))/1e-5,.15,atol=1e-7)
light=lambda I:20*.05*I/(20+.05*I)-2
ck('V43','compensation root',brentq(light,0,100),2*20/(.05*18))
ck('V43','rectangular half gross',light(400)+2,10)
ck('V43','effective saturation at characteristic suction',(1+(.04*25)**2)**(-.5),1/math.sqrt(2))
J=np.array([1/12,-20/36]); V=np.array([[4,.6],[.6,.25]])
ck('V43','delta covariance',J@V@J.T,4/144+.25*(20/36)**2-2*.6*(20/36)/12)
# V44: geometry, trapezoids and threshold.
x=np.array([1.,2.,4.]); y=3+2*x+x*x; hm,hp=np.diff(x)
ck('V44','nonuniform first derivative',-hp*y[0]/(hm*(hm+hp))+(hp-hm)*y[1]/(hm*hp)+hm*y[2]/(hp*(hm+hp)),6)
ck('V44','nonuniform second derivative',2/(hm+hp)*((y[2]-y[1])/hp-(y[1]-y[0])/hm),2)
exact=60*(np.logaddexp(0,6)-np.logaddexp(0,-4)); ck('V44','logistic area vs quadrature',quad(logistic,0,30)[0],exact)
x=np.linspace(0,30,1001); ck('V44','fine trapezoid',trap(x,logistic(x)),exact,atol=.001)
ck('V44','logistic threshold duration',30-brentq(lambda x:logistic(x)-10,0,30),18)
q=lambda x:2+.1*np.minimum(x,50)-.001*np.minimum(x,50)**2
ck('V44','quadratic plateau onset',q(50),4.5)
ck('V44','quadratic threshold width',100-brentq(lambda x:q(x)-4,0,50),100-(.1-math.sqrt(.01-.008))/.002)
ck('V44','net light at 100',light(100),2);ck('V44','two-hour carbon flux',light(100)*7200,14400)
ck('V44','signed area',trap([0,1,2],[-2,0,2]),0);ck('V44','absolute area',trap([0,1,2],[2,0,2]),2)
# V45: shared covariance and contrast scale.
V=np.array([[.09,.08],[.08,.16]]);a=np.array([1,-1]);ck('V45','shared covariance',a@V@a,.09)
lr=math.log(1.25); se=.08; ci=np.exp(lr+np.array([-1,1])*norm.ppf(.975)*se); rev=np.exp(-lr+np.array([-1,1])*norm.ppf(.975)*se)
for i in range(2):ck('V45',f'reciprocal CI bound {i}',rev[i],1/ci[1-i])
x=np.array([2,5,8]); b=8*x/(2+x); a=10*x/(2+x)
for i in range(3):ck('V45',f'dose {x[i]} ratio',a[i]/b[i],1.25)
ck('V45','dose area difference',trap(x,a)-trap(x,b),8.185714285714286);ck('V45','area linearity',trap(x,a-b),trap(x,a)-trap(x,b))
ck('V45','relative reversal',8/10,.8)
# V46: TOST CI duality, ratio boundaries, posterior masses.
for name,e,s in [('small precise',.06,.05),('large',.8,.15),('imprecise',.05,.35),('zero',0,.35),('nonzero precise',.12,.03)]:
    L,U=-.3,.3; df=24; pL=t.sf((e-L)/s,df);pU=t.cdf((e-U)/s,df);ci=e+np.array([-1,1])*t.ppf(.95,df)*s
    ck('V46',name+' TOST/CI agreement',max(pL,pU)<.05,ci[0]>L and ci[1]<U)
ck('V46','log lower reciprocal',math.exp(-math.log(1.1)),1/1.1);ck('V46','log upper reciprocal',math.exp(-math.log(.9)),1/.9)
D=np.array([-.3,-.1,0,.1,.3,.5]);L,U=-.3,.3
p=[np.mean(D<L),np.mean((D>L)&(D<U)),np.mean(D>U),np.mean((D==L)|(D==U))]
for i,exp in enumerate([0,.5,1/6,2/6]):ck('V46',f'posterior region {i}',p[i],exp)
ck('V46','posterior partition sum',sum(p),1);ck('V46','posterior noninferiority',np.mean(D>L),5/6)
# V47: contribution arithmetic and counterfactual path.
x=[0,1,4]; known=np.full(3,2.); neural=np.full(3,-1.); total=known+neural
K,N,T=trap(x,known),trap(x,neural),trap(x,total)
ck('V47','known signed integral',K,8);ck('V47','neural signed integral',N,-4);ck('V47','total signed integral',T,4)
ck('V47','neural fraction',abs(N)/(abs(K)+abs(N)),1/3);ck('V47','cancellation',1-abs(T)/(abs(K)+abs(N)),2/3)
T=2;ck('V47','known integral exact vs quadrature',quad(lambda t:-(1-np.exp(-t)),0,T)[0],-(T-1+math.exp(-T)))
ck('V47','hybrid terminal balance',-(T-1+math.exp(-T))+T,1-math.exp(-T))
e=np.array([0,0,0,.5,.5]);ck('V47','training RMSE',np.sqrt(np.mean(e[:3]**2)),0);ck('V47','holdout RMSE',np.sqrt(np.mean(e[3:]**2)),.5)
ck('V47','partition integration duration',2+1,3)
ck('V47','shallow bias',np.mean(np.array([.24,.25,.26])-.25),0);ck('V47','deep bias',np.mean(np.array([.21,.22,.23])-.25),-.03)
ck('V47','seed neural RMS difference',np.sqrt(np.mean((np.full(3,-1.1)-neural)**2)),.1)
with (out/'reference_checks.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['vignette','check','actual','expected','status']);w.writerows(rows)
print(f'{sum(r[-1]=="PASS" for r in rows)}/{len(rows)} checks passed')
for r in rows:
    if r[-1]!='PASS':print(r)
assert all(r[-1]=='PASS' for r in rows)
