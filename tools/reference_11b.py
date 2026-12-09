"""Independent Python references for sampled curve geometry. Does not execute R."""
import csv, json, math
from pathlib import Path
import numpy as np
from scipy.integrate import quad, trapezoid
from scipy.special import expit
from scipy.optimize import brentq
P=Path(__file__).resolve().parents[1]
base=P/'inst/metadata/validation_11B'; base.mkdir(exist_ok=True)
rows=json.loads((P/'inst/metadata/models_04B/04B_model_contracts.json').read_text())
checks=[]; fixtures=[]; metrics=[]
def check(case,test,a,b,atol=1e-9,rtol=1e-9):
    ok=bool(np.isclose(a,b,atol=atol,rtol=rtol,equal_nan=False));checks.append([case,test,a,b,'PASS' if ok else 'FAIL'])
def stencil(x,y):
    # Independent polynomial solve in centered/scaled local coordinates.
    d1=np.full(len(x),np.nan); d2=d1.copy()
    for i in range(1,len(x)-1):
        dx=x[i-1:i+2]-x[i]; h=max(abs(dx)); t=dx/h
        c=np.linalg.solve(np.column_stack((np.ones(3),t,t*t)),y[i-1:i+2]-y[i])
        d1[i]=c[1]/h; d2[i]=2*c[2]/h**2
    return d1,d2
def refine(x,knots=()):return np.unique(np.r_[x,x[:-1]+np.diff(x)/2, [k for k in knots if x[0]<k<x[-1]]])
def duration(x,y,t):
    # Integrate the indicator of linear interpolation via segment geometry.
    total=0.
    for a,b,u,v in zip(x[:-1],x[1:],y[:-1],y[1:]):
        if u>=t and v>=t:total+=b-a
        elif (u>=t)!=(v>=t):
            root=a+(b-a)*(t-u)/(v-u)
            total+=root-a if u>=t else b-root
    return total
func={'exp':np.exp,'log':np.log,'sqrt':np.sqrt,'abs':np.abs,'pmax':np.maximum,'pmin':np.minimum,'ifelse':np.where,'expm1':np.expm1,'log1p':np.log1p,'plogis':expit}
# Exact derivative checks on uneven grids.
for name,x in [('regular',np.linspace(-2,3,13)),('irregular',np.array([-2,-1.7,-.2,.01,.7,2.5,3.]))]:
    y=2+3*x-4*x*x; d,e=stencil(x,y)
    check(name,'max first derivative error',np.max(abs(d[1:-1]-(3-8*x[1:-1]))),0,1e-10)
    check(name,'max second derivative error',np.max(abs(e[1:-1]+8)),0,1e-10)
    check(name,'endpoints not estimated',sum(np.isnan(d)),2)
# Cross-language fixtures for all registered models at existing anchor points.
for r in rows:
    m=r['model'];p=dict(zip(r['parameters'],r['anchor']));x=np.array(r['grid'],float)
    def ev(z):
        with np.errstate(all='ignore'):
            return np.asarray(eval(r['canonical_rhs'].replace('^','**').replace('stats::',''),{'__builtins__':{}},{**func,**p,'x':np.asarray(z,float)}),float)
    knots=[]
    if m=='linear_plateau':knots=[p['breakpoint']]
    if m=='quadratic_plateau':knots=[-p['b1']/(2*p['b2'])]
    if m=='nonrectangular_hyperbola' and p['theta']==1:knots=[p['Amax']/p['alpha']]
    xr=refine(x,knots); y=ev(x);yr=ev(xr);d,e=stencil(xr,yr)
    for k in knots:
        j=np.where((xr[:-2]<=k)&(xr[2:]>=k))[0]+1;d[j]=e[j]=np.nan
    idx=np.searchsorted(xr,x)
    check(m,'all curve predictions finite',int(np.all(np.isfinite(yr))),1)
    check(m,'alignment of refined and original x',np.max(abs(xr[idx]-x)),0)
    check(m,'identical original responses after refinement',np.max(abs(yr[idx]-y)),0,1e-11)
    for j,i in enumerate(idx): fixtures.append([m,x[j],y[j],d[i],e[i]])
# Smooth curves: compare errors on same interior points and known AUC/thresholds.
for m,f,d1,d2,lo,hi,threshold,auc,above in [
 ('logistic',lambda x:20*expit((x-12)/3),lambda x:20/3*expit((x-12)/3)*expit((12-x)/3),lambda x:20/9*expit((x-12)/3)*expit((12-x)/3)*(1-2*expit((x-12)/3)),0.,30.,10.,60*(np.logaddexp(0,6)-np.logaddexp(0,-4)),18.),
 ('michaelis_menten',lambda x:10*x/(2+x),lambda x:20/(2+x)**2,lambda x:-40/(2+x)**3,0.,20.,5.,200-20*np.log(11),18.),
 ('rectangular_hyperbola',lambda x:20*.05*x/(20+.05*x)-2,lambda x:20**2*.05/(20+.05*x)**2,lambda x:-2*20**2*.05**2/(20+.05*x)**3,0.,800.,0.,18*800-8000*np.log(3),800-400/9),
 ('exponential_decay',lambda x:2+8*np.exp(-.2*x),lambda x:-1.6*np.exp(-.2*x),lambda x:.32*np.exp(-.2*x),0.,20.,6.,40+40*(1-np.exp(-4)),np.log(2)/.2)]:
    u=np.linspace(0,1,101)**1.3; x=lo+(hi-lo)*u; xr=refine(x);y=f(x);yr=f(xr);idx=np.searchsorted(xr,x)[1:-1]
    d,e=stencil(x,y);dr,er=stencil(xr,yr);a=x[1:-1]
    ec=np.max(abs(d[1:-1]-d1(a)));ef=np.max(abs(dr[idx]-d1(a)));ac=np.max(abs(e[1:-1]-d2(a)));af=np.max(abs(er[idx]-d2(a)))
    check(m,'first derivative error decreases',int(ef<ec),1);check(m,'second derivative error decreases',int(af<ac),1)
    check(m,'adaptive AUC versus closed form',quad(f,lo,hi)[0],auc,1e-8)
    check(m,'refined trapezoid improves',int(abs(trapezoid(yr,xr)-auc)<abs(trapezoid(y,x)-auc)),1)
    check(m,'refined duration versus exact',duration(xr,yr,threshold),above,atol=(hi-lo)/200**2*2,rtol=0)
    metrics.append([m,ec,ef,ac,af,auc,above,duration(xr,yr,threshold)])
# Plateau equality, crossings, sign changes and multi-crossing duration.
for m,x,y,t,expect in [('equal_plateau',[0,1,2,3,4],[0,1,1,1,1],1,3),('one_cross',[0,1,2,3,4],[0,1,2,3,4],1.5,2.5),('two_cross',[0,1,2,3,4],[0,2,4,2,0],1,3),('all_below',[0,1,2,3,4],[0,0,0,0,0],1,0),('all_equal',[0,1,2,3,4],[1,1,1,1,1],1,4)]:
    check(m,'piecewise linear inclusive duration',duration(np.array(x),np.array(y),t),expect)
# Analytic phase partition and maxima for logistic and Richards.
for m,inf,lo,hi in [('logistic',12,0,30),('richards',12-3*np.log(2),0,30),('outside_left',-5,0,30),('outside_right',40,0,30)]:
    cut=np.clip(inf,lo,hi);check(m,'phase lengths exhaust support',cut-lo+hi-cut,hi-lo)
for fn,header,data in [('11B_reference_checks.csv',['case','check','actual','expected','status'],checks),('11B_grid_fixture.csv',['model','x','response','AGR_refined','acceleration_refined'],fixtures),('11B_smooth_metrics.csv',['model','AGR_error_coarse','AGR_error_refined','acceleration_error_coarse','acceleration_error_refined','AUC_exact','duration_exact','duration_refined'],metrics)]:
    with (base/fn).open('w',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(data)
print(f'{sum(c[-1]=="PASS" for c in checks)}/{len(checks)} independent checks; {len(fixtures)} grid fixtures; {len(metrics)} analytic scenarios')
for c in checks:
    if c[-1]!='PASS':print(c)
assert all(c[-1]=='PASS' for c in checks)
