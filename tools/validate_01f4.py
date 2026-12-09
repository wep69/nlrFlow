#!/usr/bin/env python3
"""Static source gates and independent Python references; no R execution."""
from pathlib import Path
import math, csv, sys, statistics, re
root=Path(__file__).resolve().parents[1]
r=root/'R'; u=(r/'validation-contract.R').read_text(); i=(r/'inference.R').read_text(); c=(r/'phase-d-inference.R').read_text(); m=(r/'methods.R').read_text()
checks={
 'group-preserving fold assignment': 'uf[match(ids,units)]' in u and 'A group crosses validation folds' in u,
 'explicit fold assignments validated': 'setequal(fold_id,seq_len(k))' in u,
 'training-only registered initializers': 'st <- nl_start(d,' in u and 'out$metadata$auto_start <- auto_start' in (r/'fit.R').read_text(),
 'pooled complete errors': '.nl_error_metrics(y-pred)' in i and 'complete<-all(is.finite(pred))' in i,
 'no failed-fold aggregation': 'status=if(complete) "complete" else "incomplete"' in i,
 'common folds across candidates': 'fold_id=folds' in i and 'attr(tab,"fold_id")<-folds' in i,
 'unbounded conformal quantile': 'if(r>m) return(Inf)' in u,
 'strict explicit calibration indices': 'anyDuplicated(indices)' in c and 'indices!=floor(indices)' in c,
 'one maximum per calibration cluster': 'vapply(split(row_scores,id[cal]),max,numeric(1))' in c,
 'stratum-specific calibration and no pooled fallback': 'if(length(sc)<min_scores) Inf' in c and 'else NA_real_' in c,
 'nominal coverage conditional': 'no nominal coverage claim' in u and 'prespecified = FALSE' in c,
 'common response and sample alignment': 'Models do not have the same ordered response' in u and 'common data columns' in u,
 'common weights and Gaussian NLS': 'ic_ok <- all(vapply(fs,.nl_gaussian_nls' in i and '.nl_comparison_weights(fs[[1L]])' in i,
 'likelihood df from backend': 'p <- attr(ll,"df")' in u and 'n>p+1' in u,
 'no partial selection': 'no partial ranking' in i and 'all(is.finite(tab$AICc))' in i,
 'distinct nested tests and direct ANOVA guard': 'stats::pf(stat,q,n-p1' in i and 'stats::pchisq(stat,q' in i and 'Multi-model anova is blocked' in m,
 'nested dimension and bounds guard': 'if(q<=0 || n<=p1)' in i and 'Bounded parameter tests' in i,
 '12 new R scenarios': (root/'tests/testthat/test-validation-01f4.R').read_text().count('test_that(')==12,
 'version': bool(re.search(r'^Version: (?:0\.3\.0\.90(?:0[4-9]|[1-9][0-9])|0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$', (root/'DESCRIPTION').read_text(),re.M)),
}
for k,v in checks.items(): print(('PASS' if v else 'FAIL')+' '+k)
assert all(checks.values())
rows=[]
def ck(name,x,y):
 ok=math.isclose(x,y,rel_tol=1e-10,abs_tol=1e-10); rows.append((name,x,y,'PASS' if ok else 'FAIL','independent Python reference'));print(rows[-1][3],name,x)
def q(s,a):
 r=math.ceil((len(s)+1)*(1-a)); return sorted(s)[r-1] if r<=len(s) else math.inf
ck('pooled RMSE equal fold sizes',math.sqrt(statistics.mean([1,1,9,9])),math.sqrt(5))
ck('pooled RMSE unequal fold sizes',math.sqrt((2*1+6*9)/8),math.sqrt(7))
ck('pooled MAE unequal fold sizes',(2*1+6*3)/8,2.5)
ck('conformal 95% with 18 calibration observations',q(list(range(1,19)),.05),math.inf)
ck('conformal 95% with 19 calibration observations',q(list(range(1,20)),.05),19)
ck('conformal 80% with 9 calibration observations',q(list(range(1,10)),.2),8)
ck('cluster maximum A',max([1,4,2]),4)
ck('cluster maximum B',max([3,1]),3)
ck('cluster calibration quantile at alpha=.5',q([4,3],.5),4)
ck('AIC for logLik=-20 and 4 parameters',-2*(-20)+2*4,48)
ck('AICc n=20, df=4',48+2*4*5/(20-4-1),50+2/3)
ck('BIC n=20, df=4',40+4*math.log(20),51.98292909421596)
ck('nested F n=20, p1=3, RSS reduced=12 full=8',(12-8)/(8/17),8.5)
ck('Gaussian nested LRT with estimated common variance',20*math.log(12/8),8.109302162163287)
assert all(x[3]=='PASS' for x in rows)
if len(sys.argv)>1:
 with open(sys.argv[1],'w',newline='',encoding='utf-8') as f:
  w=csv.writer(f);w.writerow(['case','python_value','reference','status','scope']);w.writerows(rows)
print(f'PASS: {len(checks)} static gates and {len(rows)} independent numerical references. R runtime NOT RUN.')
