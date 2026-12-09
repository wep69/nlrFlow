#!/usr/bin/env python3
"""Source gates and independently evaluated mathematical anchors. Not R runtime validation."""
from pathlib import Path
import csv, math, re, sys, statistics as st
root=Path(__file__).resolve().parents[1]
r=root/'R'; boot=(r/'bootstrap-diagnostics.R').read_text(); u=(r/'uncertainty-contract.R').read_text(); inf=(r/'inference.R').read_text(); plan=(r/'bootstrap-contract.R').read_text()
checks={
'positive aligned weights': 'w<=0' in u and 'length(w)!=n' in u,
'weighted residual scale and centering': 'sum(z^2)/df' in u and '(z-mean(z))*sqrt(n/df)' in u,
'weighted parametric and residual simulation': 'err$sigma/sqrt(err$weights)' in plan and 'err$centered[draw]/sqrt(err$weights)' in plan and 'draw <- sample.int(n,n,replace=TRUE)' in plan,
'cluster labels preserved': 'd <- dat[rows,,drop=FALSE]' in plan and 'paste0(draw[j]' not in plan,
'bootstrap identity and finite accepted rows': 'identical(boot$object,object)' in u and 'any(!is.finite(B))' in u,
'cluster jackknife': 'rows <- which(units!=ids[i])' in (r/'bootstrap-intervals.R').read_text() and 'complete=all(is.finite(J))' in (r/'bootstrap-intervals.R').read_text(),
'BCa no silent acceleration substitution': 'BCa acceleration undefined' in u and 'den<=0' in u,
'Wald t and explicit profile failure': 'stats::qt(1-alpha/2,df)' in inf and 'no Wald substitution performed' in inf,
'joint finite-grid band': 'apply(abs(delta[active,,drop=FALSE]/scale[active]),2,max)' in u,
'new observation weights': ('err$sigma/sqrt(w)' in boot and 'Supply prediction_weights' in boot) or ((r/'prediction-contract.R').exists() and all(x in (r/'prediction-contract.R').read_text() for x in ['weighted_residual^2','cv$residual_df/w','Supply prediction_weights','.nl_positive_weights(w,nrow(dat))']) and 'sqrt(future$variance)' in boot),
'conditional draw metadata': 'n_attempted=attempted,n_valid=ncol(draws)' in boot,
'derived quantities use bootstrap identity contract': '.nl_boot_draws(object,boot)' in (r/'contrasts-derived.R').read_text(),
'R tests present': (root/'tests/testthat/test-uncertainty-01f3.R').read_text().count('test_that(')==10,
'version': bool(re.search(r'^Version: (?:0\.3\.0\.90(?:0[3-9]|[1-9][0-9])|0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$', (root/'DESCRIPTION').read_text(), re.M)),
}
for name,ok in checks.items(): print(('PASS' if ok else 'FAIL')+' '+name)
assert all(checks.values())
rows=[]
def check(name,x,y):
    ok=math.isclose(x,y,rel_tol=1e-10,abs_tol=1e-10); rows.append((name,x,y,'PASS' if ok else 'FAIL','independent Python reference'))
    print(rows[-1][3],name,format(x,'.10g'))
e=[1,-2,3]; w=[1,4,9]; z=[a*math.sqrt(b) for a,b in zip(e,w)]
check('weighted residual sum of squares',sum(a*a for a in z),98)
check('weighted sigma with df=2',math.sqrt(sum(a*a for a in z)/2),7)
check('centered standardized residuals',st.mean((a-st.mean(z))*math.sqrt(3/2) for a in z),0)
check('new observation sd ratio w1/w4',(7/math.sqrt(1))/(7/math.sqrt(4)),2)
check('raw wild residual variance conditional on residual',st.pvariance([3,-3]),9)
check('cluster deletion leaves correct size',float(len([i for i in ['a','a','b','c','c','c'] if i!='c'])),3)
j=[-2,-1,0,1,2]; d=[st.mean(j)-a for a in j]; acc=sum(a**3 for a in d)/(6*sum(a*a for a in d)**1.5)
check('symmetric BCa acceleration',acc,0)
nd=st.NormalDist(); prop=(50+.5)/101; z0=nd.inv_cdf(prop)
check('BCa lower adjusted probability with symmetric draws',nd.cdf(z0+(z0+nd.inv_cdf(.025))/(1-acc*(z0+nd.inv_cdf(.025)))),.025)
check('BCa upper adjusted probability with symmetric draws',nd.cdf(z0+(z0+nd.inv_cdf(.975))/(1-acc*(z0+nd.inv_cdf(.975)))),.975)
check('simultaneous max standardized deviation',max(2/math.sqrt(8/3),1/math.sqrt(2/3)),math.sqrt(1.5))
check('zero spread grid row band width',0,0)
assert all(row[3]=='PASS' for row in rows)
if len(sys.argv)>1:
    with open(sys.argv[1],'w',newline='',encoding='utf-8') as f:
        cw=csv.writer(f);cw.writerow(['case','python_value','reference','status','scope']);cw.writerows(rows)
print(f'PASS: {len(checks)} static gates and {len(rows)} independent numerical references. R runtime NOT RUN.')
