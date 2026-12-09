#!/usr/bin/env python3
"""Static gates and independent Python estimand references; R NOT RUN."""
from pathlib import Path
import csv,math,re,sys
import numpy as np
from scipy.optimize import brentq,minimize_scalar
from scipy.integrate import quad
from scipy.special import expit
p=Path(__file__).resolve().parents[1]; s=(p/'R/derived-estimands.R').read_text(); d=(p/'R/contrasts-derived.R').read_text(); rd=(p/'man/nl_derive.Rd').read_text(); tests=(p/'tests/testthat/test-derived-estimands-04d.R').read_text()
checks={
'version':bool(re.search(r'^Version: (?:0\.4\.0\.9004|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$',(p/'DESCRIPTION').read_text(),re.M)),
'90 exports':len(re.findall(r'^export\(',(p/'NAMESPACE').read_text(),re.M))==90,
'public optional control':all('derive_control' in t for t in [d,rd]),
'legacy default':'quantities=c("AGR","RGR","inflection","AGRmax","t50","AUC")' in d,
'five ED levels':'paste0("ED",c(10,25,50,75,90))' in s,
'dose direction':'fraction of zero-to-infinite dose response transition' in s,
'finite support and asymptotes':all(t in s for t in ['unattainable_finite','outside_support','root>=lo&&root<=hi']),
'critical branch partition':all(t in s for t in ['.nl_brain_peak(p,lo,hi)','van_genuchten=0','status="unresolved_numeric"','"multiple"','"interval"']),
'growth families':'.nl_growth_models <- function() c("logistic","gompertz","richards","chapman_richards","weibull_growth","von_bertalanffy")' in s,
'quadrature status':all(t in s for t in ['stats::integrate','absolute_error','quadrature_failed']),
'economic constraints and ties':all(t in s for t in ['input_cost/product_price','maximizers=c(lower=x,upper=upper)','ratio==p[["slope"]]','ratio==0','requires increasing Emax']),
'canonical and sample verification':all(t in d for t in ['.nl_require_sample(object)','canonical[[3L]]','registered built-in NLS fit']),
'bootstrap denominator and dynamic dimensions':all(t in d for t in ['n_defined','n_attempted','M <- matrix(NA_real_,boot$R,length(keys)','.nl_boot_draws(object,boot)']),
'10 test blocks':tests.count('test_that(')==10,
'point support metadata':all(t in d for t in ['estimand_details=z$estimand_details','support=range(grid)','extrapolated=']),
}
rows=[]
def ck(model,name,a,b,tol=1e-7):
    a=float(a);b=float(b);ok=math.isfinite(a) and math.isfinite(b) and math.isclose(a,b,rel_tol=tol,abs_tol=tol)
    rows.append(dict(model=model,check=name,observed=a,reference=b,abs_error=abs(a-b),tolerance=tol,status='PASS' if ok else 'FAIL',scope='Independent Python; R NOT RUN'))
# Effective doses: five levels, three closed inverses and two LL4 directions,
# and Brain-Cousens descending root checked by independent algebra (slope=2).
for a in [.1,.25,.5,.75,.9]:
    for name,power,sign in [('hill',2,1),('log_logistic4_decreasing',2,-1),('log_logistic4_increasing',2,1),('emax_decreasing',1,-1)]:
        x=4*math.exp(math.log(a/(1-a))/power);y0=2 if sign>0 else 10;target=y0+sign*8*a
        y=y0+sign*8*expit(power*math.log(x/4));ck(name,f'ED{int(a*100)} response',y,target)
    # target=top-a*d; (1-a)d*(x/ec)^2 - f*x - a*d=0
    f=lambda x:4+(6+.3*x)/(1+(x/3)**2)
    t=10-6*a; root=brentq(lambda x:f(x)-t,0,200)
    A=(1-a)*6/9; expected=(.3+math.sqrt(.09+4*A*6*a))/(2*A)
    ck('brain_cousens',f'ED{int(a*100)} descending root',root,expected)
# Multiple roots, tangency, plateau, and signed suction.
g=lambda x:2+8*math.exp(-.5*(x/2)**2)
for sign in [-1,1]:
    r=brentq(lambda x:g(x)-6,0,8);ck('gaussian_peak',f'critical root {sign}',sign*r,sign*2*math.sqrt(2*math.log(2)))
vg=lambda x:.1+.4/math.sqrt(1+(.2*x)**2)
for sign in [-1,1]:ck('van_genuchten',f'critical root {sign}',sign*brentq(lambda x:vg(x)-.3,0,20),sign*math.sqrt(3)/.2)
si=lambda x:10*x/(2+x+x*x/8)
ck('substrate_inhibition','peak location',minimize_scalar(lambda x:-si(x),bounds=(0,20),method='bounded').x,4,1e-5)
bc=lambda x:4+(6+.3*x)/(1+(x/3)**2)
root=brentq(lambda x:.3-12*x/9-.3*x*x/9,0,20)
ck('brain_cousens','peak location',minimize_scalar(lambda x:-bc(x),bounds=(0,20),method='bounded').x,root,1e-5)
# Growth rate maxima: six exact inflections, checked against independent
# maximization of central-difference derivative (interior smooth cases).
curves=[('logistic',lambda x:12*expit((x-4)/2),4),('gompertz',lambda x:12*np.exp(-np.exp(-.3*(x-4))),4),('richards',lambda x:12*expit((x-4)/2)**(1/2),4-2*math.log(2)),('chapman_richards',lambda x:12*(-np.expm1(-.3*x))**3,math.log(3)/.3),('weibull_growth',lambda x:-12*np.expm1(-(x/4)**2),4*math.sqrt(.5)),('von_bertalanffy',lambda x:12*(1-np.exp(-.3*x))**3,math.log(3)/.3)]
for name,fun,inf in curves:
    der=lambda x:(fun(x+1e-4)-fun(x-1e-4))/2e-4
    opt=minimize_scalar(lambda x:-der(x),bounds=(.01,20),method='bounded',options={'xatol':1e-8})
    ck(name,'maximum growth location',opt.x,inf,1e-5)
    ck(name,'maximum growth rate',der(opt.x),der(inf),1e-7)
# Quadrature against analytic integrals, split at kink.
qp=lambda x:1+4*x-x*x if x<2 else 5
ck('quadratic_plateau','integral',quad(qp,0,20,points=[2])[0],2+8-8/3+18*5)
ck('michaelis_menten','integral',quad(lambda x:10*x/(2+x),0,20)[0],10*(20-2*math.log(11)))
ck('gaussian_peak','integral',quad(g,-8,8)[0],32+8*2*math.sqrt(2*math.pi)*math.erf(8/(2*math.sqrt(2))))
# Economic optimization, independent numerical maximum of margin vs analytic
# solution, with eight families and price scenarios, including constrained ends.
curves=[('linear_plateau',lambda x:1+3*min(x,4),lambda r:4 if r<3 else 0),('quadratic_plateau',qp,lambda r:min(2,max(0,(4-r)/2))),('mitscherlich',lambda x:10-6*math.exp(-.3*x),lambda r:max(0,math.log(1.8/r)/.3)),('monomolecular',lambda x:10-8*math.exp(-.3*x),lambda r:max(0,math.log(2.4/r)/.3)),('michaelis_menten',lambda x:10*x/(2+x),lambda r:max(0,math.sqrt(20/r)-2)),('emax',lambda x:2+8*x/(3+x),lambda r:max(0,math.sqrt(24/r)-3)),('langmuir',lambda x:10*.5*x/(1+.5*x),lambda r:max(0,(math.sqrt(5/r)-1)/.5)),('rectangular_hyperbola',lambda x:10*.5*x/(10+.5*x)-1,lambda r:max(0,20*(math.sqrt(.5/r)-1)))]
scenarios=[]
for name,fun,sol in curves:
    for ratio in [.1,1,10]:
        lo,hi=0,20; x=min(hi,max(lo,sol(ratio))); margin=lambda z:fun(z)-ratio*z
        opt=minimize_scalar(lambda z:-margin(z),bounds=(lo,hi),method='bounded',options={'xatol':1e-9}); cand=[lo,hi,opt.x];best=max(cand,key=margin)
        ck(name,f'max margin ratio {ratio}',margin(x),margin(best),1e-7)
        scenarios.append(dict(model=name,product_price=1,input_cost=ratio,lower=lo,upper=hi,earliest_optimum=x,estimated_response=fun(x),margin=margin(x),scope='Synthetic independent reference'))
# explicit maximizing intervals
ck('linear_plateau','flat economic margin at equal slope',1+3*4-3*4,1)
ck('quadratic_plateau','zero cost plateau margin',qp(2),qp(20))
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
for row in rows:print(row['status'],row['model'],row['check'],row['abs_error'])
if len(sys.argv)>1:
    out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
    for file,data in [('04D_reference_checks.csv',rows),('04D_price_sensitivity.csv',scenarios)]:
        with (out/file).open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(data[0]));w.writeheader();w.writerows(data)
print(f'{sum(checks.values())}/{len(checks)} static gates; {sum(r["status"]=="PASS" for r in rows)}/{len(rows)} independent references. R NOT RUN.')
assert all(checks.values()) and all(r['status']=='PASS' for r in rows)
