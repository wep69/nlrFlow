"""Independent diagnostic identities and deterministic reference scenarios, not R execution."""
from pathlib import Path
import csv
import numpy as np
from scipy.stats import rankdata, norm
P=Path(__file__).resolve().parents[1]/'inst/metadata/bayes_08B'; P.mkdir(exist_ok=True)
checks=[]; energies=[]; draws=[]; refs=[]
def check(label, a,b,tol=1e-10):
    ok=bool(np.isclose(a,b,atol=tol,rtol=tol,equal_nan=True)); checks.append((label,a,b,'PASS' if ok else 'FAIL')); assert ok,label
def write(name,fields,rows):
    with (P/name).open('w',newline='') as f:
        w=csv.writer(f);w.writerow(fields);w.writerows(rows)
def bfmi(x):
    return np.mean(np.diff(x)**2)/np.var(x,ddof=1) if np.var(x,ddof=1)>0 else np.nan
rng=np.random.default_rng(812)
for label,e in [('alternating',np.tile([-1.,1.],10)),('ramp',np.arange(20.)),('iid',rng.normal(size=40)),('constant',np.ones(20)),('slow',np.cumsum(rng.normal(size=40)))]:
    # Algebraic alternative: ratio of sums, not means or variance functions.
    centered=e-e.mean();den=np.dot(centered,centered);num=np.dot(np.diff(e),np.diff(e));ref=num/den if den else np.nan
    check(label+' ratio',bfmi(e),ref);check(label+' shift',bfmi(e+10),ref);check(label+' scale',bfmi(-3*e),ref);check(label+' reversal',bfmi(e[::-1]),ref)
    energies.extend((label,i+1,v,ref) for i,v in enumerate(e))
def split(x):
    h=x.shape[0]//2;return np.concatenate([x[:h,:],x[-h:,:]],axis=1)
def rbasic(x):
    n=x.shape[0];w=np.var(x,axis=0,ddof=1).mean();b=n*np.var(x.mean(axis=0),ddof=1)
    return np.sqrt(((n-1)*w/n+b/n)/w) if w>0 else np.nan
def zrank(x):
    r=rankdata(x.ravel(),method='average');return norm.ppf((r-3/8)/(len(r)+1/4)).reshape(x.shape)
def rhat(x):
    if np.ptp(x)==0:return np.nan
    y=split(x);return max(rbasic(zrank(y)),rbasic(zrank(np.abs(y-np.median(y)))))
x=rng.normal(size=(400,4)); y=x.copy();y[:,0]+=2; z=x.copy();z[:,0]*=5
for label,d in [('iid',x),('location_shift',y),('scale_shift',z),('constant',np.ones_like(x))]:
    r=rhat(d);check(label+' chain permutation',rhat(d[:,::-1]),r);check(label+' affine',rhat(-2*d),r)
    refs.append((label,r));draws.extend((label,i+1,j+1,v) for (i,j),v in np.ndenumerate(d))
assert rhat(x)<1.01 and rhat(y)>1.01 and rhat(z)>1.01
write('08B_energy_fixtures.csv',['case','iteration','energy','ebfmi'],energies)
write('08B_draw_fixtures.csv',['case','iteration','chain','value'],draws)
write('08B_rhat_reference.csv',['case','rhat'],refs)
write('08B_reference_checks.csv',['check','actual','expected','status'],checks)
print(f'{len(checks)}/{len(checks)} independent mathematical checks passed; R NOT RUN')
print(refs)
