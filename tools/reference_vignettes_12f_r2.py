#!/usr/bin/env python3
"""Independent mathematical references for 12F-R2. Does not execute R or nlrFlow."""
import csv,sys,itertools,math
from pathlib import Path
import numpy as np
from scipy.optimize import least_squares,minimize_scalar
from scipy.stats import norm
out=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[1]/'inst/metadata/editorial_12F_R2'
out.mkdir(parents=True,exist_ok=True)
rows=[]; vals=[]
def check(v,name,actual,expected,tol=1e-9):
    a,b=float(actual),float(expected); rows.append((v,name,a,b,tol,'PASS' if np.isclose(a,b,rtol=tol,atol=tol) else 'FAIL'))
def value(v,name,x): vals.append((v,name,float(x)))
# V13: covariance, profile, whitening and derived estimands
V=np.array([[4,-.18],[-.18,.01]]); g=np.array([.3,8.])
check('v13','joint variance',g@V@g,.136);check('v13','independence approximation',(g*g)@np.diag(V),1);check('v13','positive definite',np.min(np.linalg.eigvalsh(V))>0,1)
value('v13','initial rate SD',np.sqrt(g@V@g)); value('v13','half response time',np.log(2)/.3);check('v13','relative half time SD',.1/.3,1/3)
x=np.linspace(.1,12,30); y=8*(-np.expm1(-.3*x))+.12*np.sin(np.arange(1,31)); h=lambda k:-np.expm1(-k*x); a=lambda k:h(k)@y/(h(k)@h(k)); rss=lambda k:np.sum((y-a(k)*h(k))**2)
opt=minimize_scalar(rss,bounds=(.03,1.5),method='bounded');check('v13','profile optimizer',opt.success,1)
for k in [.04,.15,.3,.5,1.2]:
    f=least_squares(lambda p:y-p[0]*h(k),[8.]);check('v13',f'profile nuisance {k}',a(k),f.x[0],1e-6);check('v13',f'profile below slice {k}',rss(k)<=np.sum((y-a(opt.x)*h(k))**2)+1e-10,1)
S=np.array([[4,1],[1,1]]); e=np.array([2,1]);check('v13','whitened residual identity',np.sum(np.linalg.solve(np.linalg.cholesky(S),e)**2),e@np.linalg.solve(S,e)); check('v13','known SD information ratio',(.2/.4)**2,.25)
# V16 nested unit splits and fit reference (deterministic synthetic data)
x=np.tile(np.arange(1,11.),6); group=np.repeat(np.arange(1,7),10); y=8*x/(3+x)+.12*np.sin(group)+.05*np.cos(x+group)
models={'sat':lambda x,p:p[0]*x/(p[1]+x),'exp':lambda x,p:p[0]*(-np.expm1(-p[1]*x))};starts={'sat':[8,3],'exp':[7,.3]}
def fit(mask,m):
    f=least_squares(lambda p:models[m](x[mask],p)-y[mask],starts[m],bounds=([1e-8,1e-8],[np.inf,np.inf])); assert f.success;return f.x
pred=np.full(len(x),np.nan)
for g in np.unique(group):
    tr=group!=g; te=~tr; ls=[]
    for m in models:
        l=[]
        for h in np.unique(group[tr]):
            a=tr&(group!=h); b=tr&(group==h);p=fit(a,m);l.append(np.mean((y[b]-models[m](x[b],p))**2))
            assert not np.any(a&b) and not np.any((a|b)&te)
        ls.append(np.mean(l))
    m=list(models)[np.argmin(ls)]; p=fit(tr,m);pred[te]=models[m](x[te],p);check('v16',f'outer {g} finite predictions',np.sum(np.isfinite(pred[te])),10)
check('v16','all outer predictions',np.isfinite(pred).sum(),60);value('v16','nested RMSE',np.sqrt(np.mean((pred-y)**2)))
K=np.array([3,4,5]); ll=np.array([-25,-23,-22.5]); n=30; aic=-2*ll+2*K; aicc=aic+2*K*(K+1)/(n-K-1); w=np.exp(-.5*(aicc-aicc.min()));w/=w.sum(); check('v16','AICc weights',w.sum(),1)
for i in range(3):value('v16',f'AICc {i+1}',aicc[i]);value('v16',f'BIC {i+1}',-2*ll[i]+np.log(n)*K[i])
e1=np.array([-2,1,-1,2]);e2=np.array([1,-2,2,-1]);w=np.clip(np.sum(e2**2-e1*e2)/np.sum((e1-e2)**2),0,1);check('v16','convex weight',w,.5);check('v16','combined MSE',np.mean((w*e1+(1-w)*e2)**2),.25);check('v16','individual MSE',np.mean(e1**2),2.5)
e=np.array([.4]*4+[1.2]);check('v16','pooled MSE',np.mean(e**2),.416);check('v16','equal environment MSE',np.mean([np.mean(e[:4]**2),e[4]**2]),.8)
dose=np.array([0,40,80,120]);Y=np.column_stack(([2,4,5,5.2],[2,3.2,3.9,4.4])); M=300*Y-7*dose[:,None]
for i,m in enumerate([600,800,775,600]):check('v16',f'expected margin {dose[i]}',M.mean(1)[i],m)
check('v16','optimal dose',dose[np.argmax(M.mean(1))],40)
# V22: exact finite-rank calculations, group metrics, EIV, shift analytical reference
for m,r in [(8,9),(9,10),(18,19),(19,19),(39,38),(99,95),(24,24),(16,17)]:check('v22',f'95 percent rank {m}',math.ceil((m+1)*.95),r)
check('v22','scaled score',np.max(np.arange(1,10)*.1/np.arange(1,10)),.1);check('v22','new width 2',2*.1*2,.4);check('v22','new width 5',2*.1*5,1)
C=[np.array([1,1,1,0]),np.array([1,1]),np.array([0])];check('v22','row coverage',np.concatenate(C).mean(),5/7);check('v22','unit coverage',np.mean([c.mean() for c in C]),7/12);check('v22','joint coverage',np.mean([c.all() for c in C]),1/3);check('v22','independent four coverage',.9**4,.6561)
for x,y,b,sx,sy in [(2,5,2,.5,1),(3,2,.7,.2,.5),(-1,4,-2,.4,2)]:
    z=(x/sx**2+b*y/sy**2)/(1/sx**2+b*b/sy**2); Q=(x-z)**2/sx**2+(y-b*z)**2/sy**2;check('v22',f'profile EIV {x}',Q,(y-b*x)**2/(sy**2+b*b*sx**2))
for j,expected in enumerate([.0002,.0017]):check('v22',f'local measurement variance {j}',.01**2+(np.array([.5,2])[j]*.02)**2,expected)
q=norm.ppf(.95);value('v22','population shifted coverage',norm.cdf(q-2)-norm.cdf(-q-2));check('v22','population same coverage',norm.cdf(q)-norm.cdf(-q),.9)
# V23: elasticities, Morris, information increments and design enumeration
x=np.array([.1,1,5,20]); A,K=8,3; f=A*x/(K+x); J=np.column_stack((x/(K+x),-A*x/(K+x)**2));E=J*np.array([A,K])/f[:,None]
for j in range(len(x)):check('v23',f'elasticity A {j}',E[j,0],1);check('v23',f'elasticity K {j}',E[j,1],-K/(K+x[j]))
v=np.array([.25,.75]); ee=((.4+.2)*(2*v-1)-.4*(2*v-1))/.2;check('v23','Morris signed mean',ee.mean(),0);check('v23','Morris mean absolute',np.abs(ee).mean(),.5)
M=np.array([[2,.5],[.5,1]]); j=np.array([1,2]); s=.8;check('v23','determinant increment',np.linalg.slogdet(M+np.outer(j,j)/s**2)[1]-np.linalg.slogdet(M)[1],np.log1p(j@np.linalg.solve(M,j)/s**2))
xx=np.array([.1,.5,2,4,10,40]); pairs=list(itertools.combinations(range(len(xx)),2)); grad=lambda x,K:np.column_stack((np.asarray(x)/(K+np.asarray(x)),-100*np.asarray(x)/(K+np.asarray(x))**2))
score=np.array([[np.linalg.slogdet(grad(xx[list(i)],K).T@grad(xx[list(i)],K))[1] for K in [2,4,8]] for i in pairs]); c=grad([2],4)[0]; cv=[]
for i in pairs:
    J=grad(xx[list(i)],4); M=J.T@J;cv.append(c@np.linalg.solve(M,c));check('v23',f'pair {i} determinant',np.linalg.det(M),np.linalg.det(J)**2,1e-7)
# Cross-check c-optimal variance against the squared interpolation weights in the linearized model.
for k,i in enumerate(pairs):
    J=grad(xx[list(i)],4); weights=np.linalg.solve(J.T,c); check('v23',f'pair {i} target variance',cv[k],weights@weights,1e-7)
check('v23','c target minimum no greater than measuring target',min(cv)<=1+1e-8,1)
value('v23','minimum target variance',min(cv))
for name,idx in [('D',np.argmax(score[:,1])),('maximin',np.argmax(score.min(1))),('average',np.argmax(score.mean(1)))]:
    value('v23',name+' first',xx[pairs[idx][0]]);value('v23',name+' second',xx[pairs[idx][1]])
rho=.8;check('v23','correlated information',np.ones(2)@np.linalg.solve([[1,rho],[rho,1]],np.ones(2)),2/(1+rho))
# V28: unit invariance, Pareto, domain and conservation
x=np.array([.1,1,5,20]);f=lambda x,Q,K:Q*K*x/(1+K*x)
for i in range(len(x)):check('v28',f'unit invariance {i}',f(x[i],100,.25),f(1000*x[i],100,.00025))
C=np.array([2,4,5,7,9,12]);L=np.array([.9,.65,.68,.42,.42,.35]);nd=[i+1 for i in range(len(C)) if not np.any((C<=C[i])&(L<=L[i])&((C<C[i])|(L<L[i])))];check('v28','Pareto correct set',nd==[1,2,4,6],1)
f1=lambda x:8*x/(3+x);f2=lambda x:8*(-np.expm1(-x/3));rm=lambda x:np.sqrt(np.mean((f1(x)-f2(x))**2));check('v28','broad discrepancy exceeds short',rm(np.linspace(.1,15,100))>rm(np.linspace(.001,.1,100)),1);check('v28','half response',f1(3),4);value('v28','alternative at x=3',f2(3))
t=np.linspace(0,10,50);a=10*np.exp(-.2*t);b=10-a;rate=.2*a;check('v28','conserved amount',np.max(np.abs(a+b-10)),0);check('v28','correct flux',np.max(np.abs(-rate+rate)),0);check('v28','wrong flux',np.max(np.abs(-rate+.8*rate)),.4)
x=np.array([0,10,50,100]);check('v28','centered prediction',np.max(np.abs((4+.08*(x-25))-(4-.08*25+.08*x))),0);x=np.linspace(0,20,100);check('v28','algebraic equivalence',np.max(np.abs(x/(1+x)-(1-1/(1+x)))),0)
check('v28','pole missed on integer grid',np.all(np.isfinite(1/(np.arange(1,5)-2.5))),1);check('v28','pole denominator',2.5-2.5,0)
# Fixed library benchmark with independently seeded Python noise (not R RNG replay)
rng=np.random.default_rng(281202); x=np.linspace(.2,20,100); truth=60*x/(4+x);y=truth+rng.normal(0,.25,len(x)); tr=x<=5; te=~tr
for deg in [1,2]:
    p=np.polyfit(x[tr],y[tr],deg); value('v28',f'Python fixed-library polynomial {deg} RMSE',np.sqrt(np.mean((np.polyval(p,x[te])-truth[te])**2)))
p=least_squares(lambda p:p[0]*x[tr]/(p[1]+x[tr])-y[tr],[55,3],bounds=(1e-8,np.inf));check('v28','fixed-library fit success',p.success,1);value('v28','Python fixed-library rational RMSE',np.sqrt(np.mean((p.x[0]*x[te]/(p.x[1]+x[te])-truth[te])**2)))
# V29: discrimination, information, feasibility, value of information
ref=lambda x:np.sum((2*np.array(x)-np.mean(2*np.array(x)))**2)
check('v29','refit one',ref([4]),0);check('v29','refit two',ref([1,4]),18);check('v29','noise adjusted rank',np.argmax(np.array([3,2])**2/np.array([3,.5])**2),1)
x=np.arange(0,161,10);D=.25*(2+6*(-np.expm1(-.025*x))-(2+6*x/(40+x)))**2;existing=[0,20,60];selected=[]
for i in range(2):
    eligible=np.min(abs(x[:,None]-np.array(existing+selected)[None,:]),axis=1)>=20;assert eligible.any();idx=np.argmax(np.where(eligible,D,-np.inf)); selected.append(int(x[idx])); value('v29',f'batch selected {i+1}',x[idx]);check('v29',f'batch feasible {i+1}',np.min(np.diff(sorted(existing+selected)))>=20,1)
M=np.array([[4,4],[2,10],[-5,15]]);p=np.array([.5,.5]);check('v29','value of perfect info',p@M.max(0)-max(M@p),3.5)
choices=np.array(list(itertools.product([0,1],repeat=3))); score=choices@np.array([9,6,5]);cost=choices@np.array([6,3,3]);idx=np.argmax(np.where(cost<=6,score,-np.inf));check('v29','budget max',score[idx],11);check('v29','budget selected',np.array_equal(choices[idx],[0,1,1]),1)
for s,expected in [(1,2),(2,.5)]:check('v29',f'Gaussian KL SD {s}',2**2/(2*s*s),expected)
w=np.array([.8,.2]);p=np.array([5,9]);check('v29','weighted mean',w@p,5.8);check('v29','weighted spread',w@(p-w@p)**2,2.56)
for file,header,data in [('reference_checks.csv',['vignette','check','value','expected','tolerance','status'],rows),('reference_values.csv',['vignette','quantity','value'],vals)]:
    with (out/file).open('w',newline='') as f:wr=csv.writer(f);wr.writerow(header);wr.writerows(data)
print(f'{sum(r[-1]=="PASS" for r in rows)}/{len(rows)} checks; native R NOT RUN')
for r in rows:
    if r[-1]!='PASS':print(r)
assert all(r[-1]=='PASS' for r in rows)
