"""Independent reference; not execution of the R implementation."""
from pathlib import Path
import csv
import numpy as np
from scipy.optimize import linprog, minimize_scalar
p=Path(__file__).resolve().parents[1]/'inst/metadata/validation_09E';p.mkdir(exist_ok=True)
checks=[]; rows=[]; prices=[]
def check(name, got, want, atol=1e-9):
    ok=bool(np.allclose(got,want,rtol=0,atol=atol,equal_nan=True))
    checks.append((name,'PASS' if ok else 'FAIL')); assert ok,(name,got,want)
def tail(x,w,a):
    # Integrate inverse CDF across exact probability intervals.
    j=np.argsort(x); right=np.cumsum(w[j]); left=np.r_[0,right[:-1]]
    return np.dot(x[j],np.maximum(0,np.minimum(right,a)-left))/a
def tail_lp(x,w,a):
    # Dual lower-tail representation: minimize over density distortions.
    z=linprog(x,A_eq=np.ones((1,len(w))),b_eq=[1],bounds=[(0,min(1,wi/a)) for wi in w],method='highs')
    assert z.success,z.message
    return z.fun
for i,(x,w) in enumerate([(np.array([0.,10,20]),np.array([.1,.4,.5])),(np.array([2.,2,-4,9]),np.array([.1,.3,.2,.4])),(np.array([3.]),np.array([1.])),(np.array([-10.,-4,-1]),np.array([.3,.2,.5]))]):
    for a in [.05,.25,.6,1.]:
        t=tail(x,w,a);check(f'tail LP {i} {a}',t,tail_lp(x,w,a));check(f'permutation {i} {a}',t,tail(x[::-1],w[::-1],a))
check('fractional atom',tail(np.array([0.,10,20]),np.array([.1,.4,.5]),.25),6)
# continuous exponential benchmark: derivative and independent bounded optimizer
x=np.linspace(0,200,2001); y=2+6*(-np.expm1(-.025*x)); pp=300
for c in [0.,5.,15.,30.,45.,60.]:
    exact=200 if c==0 else np.clip(np.log(pp*6*.025/c)/.025,0,200)
    margin=lambda d: pp*(2+6*(-np.expm1(-.025*d)))-c*d
    opt=minimize_scalar(lambda d:-margin(d),bounds=(0,200),method='bounded',options={'xatol':1e-9})
    optx=max([0.,200.,opt.x],key=margin)
    grid=x[np.argmax(pp*y-c*x)]
    check(f'continuous margin cost {c}',margin(optx),margin(exact),atol=1e-6)
    assert abs(grid-exact)<=.100001; checks.append((f'grid proximity cost {c}','PASS'))
    prices.append((c,exact,grid,margin(grid)))
# independent scenarios in natural margin units
m=np.array([[4.,4],[2,10],[-5,14]]); w=np.array([.4,.6]); oracle=m.max(axis=0); rg=oracle-m
expected=m@w; lower=np.array([tail(r,w,.2) for r in m]); worst=rg.max(axis=1)
check('expected margins',expected,[4,6.8,6.4]);check('lower margins',lower,[4,2,-5]);check('worst regret',worst,[10,4,9]);check('expected action',expected.argmax(),1);check('tail action',lower.argmax(),0);check('regret action',worst.argmin(),1)
for d in range(3):rows.append((d,expected[d],lower[d],worst[d]))
y=np.array([[1.,4],[3,4],[6,8]]); m=y-2*np.arange(3)[:,None]; ok=(y>=3)&(m>=2); prob=ok@np.array([.5,.5]);check('joint threshold',prob,[.5,.5,1]);check('physical mask',np.where((prob>=.5)&[True,True,False])[0],[0,1]);check('joint not product of marginal probabilities',prob[0],.5)
y=np.array([[2.,5],[5,3]]); pprice=np.array([10.,1]);check('joint prices and yields',(y*pprice)@np.array([.5,.5]),[12.5,26.5]);check('price independence not assumed',((y@np.array([.5,.5]))*5.5),[19.25,22]);
for name,header,data in [('09E_checks.csv',['check','status'],checks),('09E_risk.csv',['dose','expected_margin','lower_tail_margin','worst_regret'],rows),('09E_prices.csv',['input_cost','continuous_dose','grid_dose','grid_margin'],prices)]:
    with (p/name).open('w',newline='') as f:wr=csv.writer(f);wr.writerow(header);wr.writerows(data)
print(f'{len(checks)}/{len(checks)} independent checks passed; native R NOT RUN')
