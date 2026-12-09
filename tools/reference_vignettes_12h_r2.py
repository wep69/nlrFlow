#!/usr/bin/env python3
"""Independent numerical checks of the 12H-R2 laboratories, not native R tests."""
from pathlib import Path
import csv, math, tempfile
import numpy as np
from scipy.special import expit
from scipy.integrate import quad
from scipy.optimize import brentq
from scipy.stats import norm,t
out=Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12H_R2'; out.mkdir(parents=True,exist_ok=True)
rows=[]
def ck(v,label,actual,expected,atol=1e-10,rtol=1e-10):
    ok=bool(np.isclose(actual,expected,atol=atol,rtol=rtol));rows.append([v,label,float(actual),float(expected),'PASS' if ok else 'FAIL'])
def trap(x,y):return float(np.sum(np.diff(x)*(np.array(y)[1:]+np.array(y)[:-1])/2))
def holm(p):
    p=np.asarray(p);i=np.argsort(p);q=np.empty_like(p);q[i]=np.minimum(1,np.maximum.accumulate(p[i]*np.arange(len(p),0,-1)));return q
# V14: publication numeric representation, finite-family coverage labels.
e=np.array([-.4,.3,1.2]); s=np.array([.25,.25,.4]); c=t.ppf(.975,24); cb=t.ppf(1-.05/6,24)
for i in range(3):
    ck('V14',f'interval width row {i}',(e[i]+c*s[i])-(e[i]-c*s[i]),2*c*s[i]);ck('V14',f'Bonferroni wider row {i}',cb*s[i]>c*s[i],True)
    ck('V14',f'raw p via symmetry {i}',2*t.sf(abs(e[i]/s[i]),24),2*t.cdf(-abs(e[i]/s[i]),24))
p=2*t.sf(abs(e/s),24);q=holm(p)
ck('V14','adjusted p never smaller',np.all(q>=p),True)
ck('V14','lognormal mean via moment formula',10*math.exp(.4**2/2),math.exp(math.log(10)+.4**2/2))
ck('V14','lognormal median',math.exp(math.log(10)),10)
x=np.arange(0,32.01,.5); shared=x[(x>=5)&(x<=25)&(x>=7)&(x<=28)]
ck('V14','shared range minimum',shared.min(),7);ck('V14','shared range maximum',shared.max(),25);ck('V14','shared grid count',len(shared),37)
ck('V14','rounding equality',round(.04994,3)==round(.05004,3),True);ck('V14','decision differs',(.04994<.05)!=(.05004<.05),True)
with tempfile.TemporaryDirectory() as d:
    f=Path(d)/'test.csv';f.write_text('id,value,available\ncase_01,0.04994,TRUE\ncase_02,0.05004,TRUE\ncase_03,NA,FALSE\n');rr=list(csv.DictReader(f.open()))
    ck('V14','CSV identifiers', [r['id'] for r in rr]==['case_01','case_02','case_03'],True);ck('V14','CSV missing token',rr[2]['value']=='NA',True)
# V15: distinct estimands, numerical information, simulation reporting.
for w,expected in [(.75,.35),(.25,.65)]:ck('V15',f'standardization {w}',w*.2+(1-w)*.8,expected)
H=np.diag([100,.01]);ck('V15','information condition',np.linalg.cond(H),10000)
for i,z in enumerate([.01,100]):ck('V15',f'inverse information {i}',np.linalg.inv(H)[i,i],z)
for name,vals,success,expected in [('A',[.5]*8+[np.nan]*2,.8,.5),('B',[.6]*10,1,.6)]:
    ck('V15',name+' availability',np.isfinite(vals).mean(),success);ck('V15',name+' conditional RMSE',np.nanmean(vals),expected)
ck('V15','empirical coverage',188/200,.94);ck('V15','coverage MCSE',math.sqrt(.94*.06/200),.0167928556,atol=1e-8)
ck('V15','positive pinball',2*.9,1.8);ck('V15','negative pinball',-2*(.9-1),.2)
ck('V15','covering attempt fraction',.95*80/100,.76)
# V43: inverse landmarks, covariance, unit invariance, support.
ml=lambda x:40*expit((x-16)/4);mg=lambda x:40*np.exp(-np.exp(-(x-16)/4))
for target in [10,20,30,38]:
    tl=16+4*np.log(target/(40-target));tg=16-4*np.log(-np.log(target/40))
    ck('V43',f'logistic root {target}',brentq(lambda x:ml(x)-target,-10,60),tl);ck('V43',f'Gompertz root {target}',brentq(lambda x:mg(x)-target,-10,60),tg)
V=np.array([[4,.3,.6],[.3,1,.1],[.6,.1,.25]]);D=np.diag([.001,24,24]);W=D@V@D
corr=lambda C:C/np.sqrt(np.outer(np.diag(C),np.diag(C)))
ck('V43','covariance positive definite',np.linalg.eigvalsh(V).min()>0,True)
for i in range(3):
    for j in range(i+1,3):ck('V43',f'correlation invariant {i}-{j}',corr(V)[i,j],corr(W)[i,j])
g=np.array([1/12,0,-20/36]);gn=np.array([1/288,0,-.020/(4*72**2)])
ck('V43','rate variance units',gn@W@gn*24000**2,g@V@g)
f=lambda x,A,K:A*x/(K+x)
ck('V43','capacity crossing',brentq(lambda x:f(x,12,3)-f(x,18,9),.1,30),9)
ck('V43','early capacity ranking',f(1,12,3)>f(1,18,9),True);ck('V43','late capacity ranking',f(30,12,3)<f(30,18,9),True)
for x in [1,10,100,1000]:ck('V43',f'power conversion {x}',2*x**.6,2*1000**.6*(x/1000)**.6)
ck('V43','power-transform derivative',2*(1000**(.6+1e-6)-1000**(.6-1e-6))/(2e-6),2*1000**.6*np.log(1000),atol=1e-5)
ck('V43','small-x indistinguishability',abs(f(.1,20,10)-f(.1,40,20))<.002,True)
ck('V43','large-x separation',f(20,40,20)-f(20,20,10),20-40/3)
a=np.log(4); V=np.array([[1,-.2],[-.2,.25]]);v=np.array([1,a]);ck('V43','target time variance',v@V@v,1+.25*a*a-.4*a)
ck('V43','maximum rate kg/hour to g/day',.030/(4*80)*24000,2.25)
ck('V43','effective saturation scale',(.25-.08)/(.42-.08),(25-8)/(42-8));ck('V43','effective saturation half',(.25-.08)/(.42-.08),.5)
# V44: integration, threshold sensitivity, sign changes and grid convergence.
sp=lambda z:np.logaddexp(0,z)
area=lambda a,b,A,mid,s:A*s*(sp((b-mid)/s)-sp((a-mid)/s))
m0=lambda x:20*expit((x-12)/3);m1=lambda x:24*expit((x-15)/3)
for a,b in [(0,12),(0,30),(15,30)]:ck('V44',f'area difference {a}-{b}',area(a,b,24,15,3)-area(a,b,20,12,3),quad(lambda x:m1(x)-m0(x),a,b)[0])
ck('V44','early area negative',area(0,12,24,15,3)-area(0,12,20,12,3)<0,True);ck('V44','late area positive',area(15,30,24,15,3)-area(15,30,20,12,3)>0,True)
inv=lambda c:12+3*np.log(c/(20-c))
for c in [5,10,15,19]:ck('V44',f'threshold sensitivity {c}',(inv(c+1e-5)-inv(c-1e-5))/2e-5,60/(c*(20-c)),atol=1e-7)
for a,b,h in [(-2,2,1),(-2,-2,1),(-1,3,2),(4,-1,3)]:
    expected=h*(abs(a)+abs(b))/2 if a*b>=0 else h*(a*a+b*b)/(2*(abs(a)+abs(b)))
    points=[-h*a/(b-a)] if a*b<0 else None
    ck('V44',f'absolute interpolant {a},{b},{h}',quad(lambda x:abs(a+(b-a)*x/h),0,h,points=points)[0],expected)
q=lambda x:5+4*x-x*x
ck('V44','left threshold root',brentq(lambda x:q(x)-8,0,2),1);ck('V44','right threshold root',brentq(lambda x:q(x)-8,2,5),3);ck('V44','tangent peak',q(2),9)
h=2.**(-np.arange(1,11));der=(np.exp(-(1+h))-np.exp(-(1-h)))/(2*h);err=abs(der+np.exp(-1))
for i,r in enumerate(err[:5]/err[1:6]):ck('V44',f'quadratic convergence {i}',3.9<r<4.1,True)
ck('V44','bootstrap example sample sd',np.std([1.4,1.8,2,1.6],ddof=1),math.sqrt(1/15))
ck('V44','deficit exposure',trap([0,2,5],[0,10,4]),31);ck('V44','uptake integral',.5*4+1*2,4)
# V45: gradients, covariance and finite family contrasts.
beta=np.array([8.,2.,2.]);f=lambda b,x,z:(b[0]+z*b[1])*x/(b[2]+x)
def fd(fun,b,h=1e-5):return np.array([(fun(b+v*h)-fun(b-v*h))/(2*h) for v in np.eye(len(b))])
x=np.array([2,5,8]);G=np.array([[0,v/(2+v),-2*v/(2+v)**2] for v in x]);gl=np.array([1/10-1/8,1/10,0])
for i,v in enumerate(x):
    for j,(a,b) in enumerate(zip(fd(lambda b:f(b,v,1)-f(b,v,0),beta),G[i])):ck('V45',f'difference gradient {v}-{j}',a,b,atol=1e-8)
    for j,(a,b) in enumerate(zip(fd(lambda b:np.log(f(b,v,1)/f(b,v,0)),beta),gl)):ck('V45',f'log-ratio gradient {v}-{j}',a,b,atol=1e-8)
V=np.array([[.25,-.08,.04],[-.08,.16,.02],[.04,.02,.09]]);C=G@V@G.T;ck('V45','rank',np.linalg.matrix_rank(G),2);ck('V45','positive covariance',np.linalg.eigvalsh(V).min()>0,True)
W=np.array([[1.5,3,1.5],[-1/3,1/3,0],[0,-1/3,1/3]]);d=f(beta,x,1)-f(beta,x,0);v=W@d
ck('V45','area contrast',v[0],trap(x,d));ck('V45','reference area numeric',v[0],8.185714285714286)
for i in range(2):ck('V45',f'secant {i}',v[i+1],np.diff(d)[i]/np.diff(x)[i])
for i in range(3):ck('V45',f'transformed covariance diagonal {i}',(W@C@W.T)[i,i],((W@G)@V@(W@G).T)[i,i])
for i,(a,b) in enumerate(zip(holm([.012,.031,.2]),[.036,.062,.2])):ck('V45',f'Holm {i}',a,b)
ck('V45','Bonferroni t critical greater',t.ppf(1-.05/6,30)>t.ppf(.975,30),True)
d=30*expit((np.array([5,10,30])-17)/3)-24*expit((np.array([5,10,30])-14)/3)
for i,sign in enumerate([-1,-1,1]):ck('V45',f'cultivar direction {i}',np.sign(d[i]),sign)
C=np.diag([.09,.16,.25])+.04;g=np.array([1,-1,0]);ck('V45','shared control cancellation',g@C@g,.25)
for i,z in enumerate([.13,.20,.29]):ck('V45',f'shared control variance {i}',C[i,i],z)
# V46: normal power and claims, orientation, posterior alignment and decision.
for p,z in [(200,.3),(300,.2),(450,60/450)]:ck('V46',f'break even {p}',60/p,z)
limit=.3/t.ppf(.95,24);ck('V46','SE feasibility range',.15<limit<.2,True)
for s,z in [(.05,True),(.15,True),(.25,False)]:ck('V46',f'equivalence at zero {s}',t.ppf(.95,24)*s<.3,z)
def power(d,s):
    lo=-.3+norm.ppf(.95)*s;hi=.3-norm.ppf(.95)*s
    return 0 if lo>=hi else norm.cdf((hi-d)/s)-norm.cdf((lo-d)/s)
ck('V46','zero power when acceptance empty',power(0,.25),0);ck('V46','power at precise zero',power(0,.05)>.99,True);ck('V46','power symmetry',power(.1,.08),power(-.1,.08))
for d,s in [(0,.05),(.1,.08),(0,.12),(.05,.1)]:
    lo=-.3+norm.ppf(.95)*s;hi=.3-norm.ppf(.95)*s;ck('V46',f'power quadrature {d}/{s}',power(d,s),quad(lambda v:norm.pdf(v,d,s),lo,hi)[0] if hi>lo else 0)
E=np.array([.12,.8,-.55,.05]);S=np.array([.03,.1,.08,.35]);pL=norm.sf((E+.3)/S);pU=norm.cdf((E-.3)/S);P=np.column_stack([np.maximum(pL,pU),norm.sf((E-.3)/S),norm.cdf((E+.3)/S),pL,2*norm.sf(abs(E/S))]);Q=holm(P.ravel()).reshape(P.shape)
ck('V46','adjustment monotonicity',np.all(Q>=P),True)
for i,j,label in [(0,0,'small equivalence'),(1,1,'large benefit'),(2,2,'negative harm')]:ck('V46',label,Q[i,j]<.05,True)
ck('V46','uncertain all fail',np.all(Q[3]>.05),True)
ck('V46','reversed effect',np.exp(-np.log(.85)),1/.85)
for a,b in zip(np.exp(-np.log([1.05,.8])),[1/1.05,1/.8]):ck('V46',f'reversed bound {b}',a,b)
D=np.array([[.05,.4],[.1,.1],[-.05,.02],[0,0],[.12,-.1],[.4,.12]]); inside=(D>-.3)&(D<.3)
for i in range(2):ck('V46',f'marginal interior {i}',inside[:,i].mean(),5/6)
ck('V46','joint disjoint failures',inside.all(axis=1).mean(),4/6);D[:,1]=D[::-1,1];ck('V46','joint aligned failures',((D>-.3)&(D<.3)).all(axis=1).mean(),5/6)
ck('V46','posterior indicator MCSE',np.sqrt(.95*.05/1000),.00689202438,atol=1e-8)
ck('V46','loss threshold',100*(10/110),10*(1-10/110))
LB=np.array([-.04,22])-norm.ppf(.95)*np.array([.06,5]);ck('V46','yield individual criterion',LB[0]>-.2,True);ck('V46','saving individual criterion',LB[1]>15,False)
ck('V46','exploratory symmetric boundary',max(abs(-.12),abs(.24)),.24)
# V47: signed/magnitude and state accounting.
tm=[0,1,3,6];k=np.array([2,1,-1,-2]);u=np.array([-1,-1,2,1]);tot=k+u
for label,y,v in [('known',k,-3),('neural',u,4.5),('total',tot,1.5)]:ck('V47','signed '+label,trap(tm,y),v)
for label,y,v in [('known',k,8),('neural',u,8.5),('total',tot,4.5)]:ck('V47','magnitude '+label,trap(tm,abs(y)),v)
ck('V47','signed closure',trap(tm,k)+trap(tm,u),trap(tm,tot));ck('V47','neural fraction',trap(tm,abs(u))/(trap(tm,abs(k))+trap(tm,abs(u))),8.5/16.5);ck('V47','cancellation',1-trap(tm,abs(tot))/16.5,12/16.5)
ck('V47','endpoint discrepancy',22-20-trap(tm,tot),.5)
ck('V47','sign-changing interval true absolute',quad(lambda t:abs(1-2*t/3),0,3,points=[1.5])[0],1.5)
for c,b,d,z in [(10,1.3,.2,26),(6,1.5,.3,27)]:ck('V47',f'layer stock {c}',10*c*b*d,z)
ck('V47','sampled RMSE',np.sqrt(np.mean(np.array([0,0,0,4])**2)),2)
ck('V47','linear error integral',quad(lambda t:(.5*(t-2))**2,2,10)[0]/10,128/30)
ck('V47','trapezoidal squared error',trap([0,1,2,10],[0,0,0,16])/10,6.4)
ck('V47','water storage',(.24-.20)*300,12);ck('V47','water closure',(.24-.2)*300-(20-5-4),1)
ck('V47','seed prediction RMS',np.sqrt(np.mean((np.arange(10,14)-np.arange(10,14))**2)),0);ck('V47','seed neural RMS',np.sqrt(np.mean((np.full(4,-2)-np.full(4,-1))**2)),1)
ck('V47','relative RMSE improvement',(2-1.5)/2,.25)
ck('V47','mixed alignment accepted',abs(1000-1000.01)<=.001+1e-5*1000.01,True);ck('V47','absolute-only alignment rejected',abs(1000-1000.01)>.001,True)
with (out/'reference_checks.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['vignette','check','actual','expected','status']);w.writerows(rows)
for v in sorted({r[0] for r in rows}):
    r=[x for x in rows if x[0]==v];print(v,sum(x[-1]=='PASS' for x in r),'/',len(r))
failed=[r for r in rows if r[-1]!='PASS'];print(f'{len(rows)-len(failed)}/{len(rows)} passed; native R/Julia NOT RUN')
if failed:
    for r in failed: print('FAIL',r)
    raise SystemExit(1)
