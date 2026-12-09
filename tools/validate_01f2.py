#!/usr/bin/env python3
"""Static source gates plus independent mathematical reference checks.
Does not execute R or certify the package's runtime implementation.
"""
from pathlib import Path
import csv, math, re, sys
root=Path(__file__).resolve().parents[1]
R=root/'R'
registry=(R/'model-registry.R').read_text()
checks={
 'eight model contracts': all(f'{m}=' in (R/'model-admissibility.R').read_text() for m in ['van_genuchten','richards','brain_cousens','michaelis_menten','gaussian_peak','quadratic_plateau','freundlich','substrate_inhibition']),
 'van Genuchten magnitude': ('log(abs(x))' in registry or '(alpha*abs(x))^n' in registry) and 'alpha*pmax(x,0)' not in registry,
 'Freundlich zero': 'Kf * x^(1/n)' in registry,
 'Brain Cousens nominal location': 'log(x)-log(EC50)' in registry and 'nominal location' in registry,
 'admissibility in fit, refit, prediction and simulation': all(token in (R/file).read_text() for file,token in [('fit.R','.nl_check_registered_fit(out)'),('fit-specification.R','.nl_check_registered_fit(out)'),('methods.R','.nl_model_domain(object$model'),('simulation.R','.nl_check_model_parameters')]),
 'analytic inflection, no false unique root': all(token in (R/'derived-geometry.R').read_text() for token in ['xmid-scal*log(nu)','c(mu-sigma,mu+sigma)','michaelis_menten=numeric()','if(length(z)==1L) z else NA_real_']),
 'uncertainty denominators': all(token in (R/'contrasts-derived.R').read_text() for token in ['n_defined=','n_draws=','n_attempted','summarize_draws(M)']),
 'ten R test scenarios': (root/'tests/testthat/test-model-math-01f2.R').read_text().count('test_that(')==10,
 'version': bool(re.search(r'^Version: (?:0\.3\.0\.90(?:0[2-9]|[1-9][0-9])|0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$', (root/'DESCRIPTION').read_text(),re.M)),
}
for k,v in checks.items(): print(('PASS' if v else 'FAIL')+' '+k)
assert all(checks.values())
# Independent scalar reference expressions; the analytical values are compared
# with point evaluations / finite differences, not against executed R code.
rows=[]
def test(id,observed,reference,tol=1e-8):
    ok=math.isclose(observed,reference,rel_tol=tol,abs_tol=tol)
    rows.append((id,observed,reference,tol,'PASS' if ok else 'FAIL','Python reference only'))
def d2(f,x,h=1e-3): return (f(x+h)-2*f(x)+f(x-h))/h**2
vg=lambda x:.1+.4/(1+(.2*abs(x))**2)**.5
test('VG signed suction -5',vg(-5),.382842712474619)
test('VG saturation',vg(0),.5)
test('VG sign symmetry',vg(-5),vg(5))
test('Freundlich at zero',2*0**.5,0)
rich=lambda x:10/(1+math.exp((4-x)/2))**.5
ri=4-2*math.log(2)
test('Richards inflection curvature',d2(rich,ri),0,1e-6)
test('Richards curvature changes sign',float(d2(rich,ri-.5)*d2(rich,ri+.5)<0),1)
mm=lambda x:10*x/(3+x)
test('MM strict concavity on sampled support',float(all(d2(mm,x)<0 for x in range(1,11))),1)
test('MM finite-range midpoint',mm(1.875),(mm(0)+mm(10))/2)
g=lambda x:2+8*math.exp(-.5*(x/2)**2)
for v in [-2,2]: test(f'Gaussian curvature at {v}',d2(g,v),0,1e-6)
test('Gaussian peak',g(0),10)
qp=lambda x:1+4*x-x*x if x<2 else 5
test('Quadratic plateau',qp(2),5)
test('Quadratic plateau stationary left slope',(qp(2)-qp(2-1e-5))/1e-5,0,2e-5)
si=lambda x:10*x/(2+x+x*x/8)
test('Substrate inhibition peak',si(4),5)
test('Substrate inhibition local maximum',float(si(4)>si(3.99) and si(4)>si(4.01)),1)
bc=lambda x:2+(10+.5*x)/(1+(x/3)**2)
ed=(.9+math.sqrt(.9**2+36))/2
test('Brain Cousens nominal location',bc(3),7.75)
test('Brain Cousens descending ED50',bc(ed),7)
test('Brain Cousens descending direction',float(bc(ed+.01)<bc(ed-.01)),1)
for row in rows: print(row[4],row[0],f'{row[1]:.10g}')
if len(sys.argv)>1:
    with open(sys.argv[1],'w',newline='',encoding='utf-8') as f:
        w=csv.writer(f);w.writerow(['case','python_value','reference','tolerance','status','scope']);w.writerows(rows)
assert all(row[4]=='PASS' for row in rows)
print(f'PASS: {len(checks)} static checks and {len(rows)} independent Python reference checks; R runtime NOT RUN.')
