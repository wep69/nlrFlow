"""Source checks and reconciliation of recorded independent simulations. R NOT RUN."""
from pathlib import Path
import csv,re,math
p=Path(__file__).resolve().parents[1];m=p/'inst/metadata/bootstrap_06D'
read=lambda n:(p/n).read_text(); rows=lambda n:list(csv.DictReader((m/n).open()))
a=read('R/bootstrap-intervals.R');d=read('R/contrasts-derived.R');i=read('R/inference.R');u=read('R/uncertainty-contract.R');b=read('R/bootstrap-diagnostics.R')
f=rows('06D_fit_attempts.csv');r=rows('06D_interval_attempts.csv');s=rows('06D_coverage_summary.csv');v=rows('06D_reference_checks.csv');t=rows('06D_tail_sensitivity_attempts.csv');ts=rows('06D_tail_sensitivity_summary.csv')
g={'version':any('Version: '+v+'\n' in read('DESCRIPTION') for v in ('0.6.0.9004','0.7.0','0.7.0.9001','0.7.0.9002')),'90 exports':len(re.findall(r'^export\(',read('NAMESPACE'),re.M))==90,'four methods':all(x in i for x in ['"percentile"','"basic"','"bca"','"studentized"']),
'v5 retained':'contract_version=5L' in b and 'contract_version,5L' in u,'basic reflected quantiles':'2*estimate-rev(q)' in a,'studentized pivot and reverse':'piv <- (x-estimate)/se[keep]' in a and 'estimate-se0*rev' in a,
'parent and child covariance':".nl_covariance_report(object,'model')" in a and ".nl_covariance_report(child,'model')" in a,'replay hashes and coefficients':all(x in a for x in ['rows_sha256','response_sha256','Replay coefficients differ','keep_resamples=TRUE']),
'whole unit deletion':'rows <- which(units!=ids[i])' in a,'DBC block identity':'d$type!=\'DBC\'' in a and '.nl_design_nested(d$row_keys$block,units)' in a,'complete BCa refits':'boot$n_valid!=boot$R' in a,'no jackknife fallback':'complete=all(is.finite(J))' in a and 'incomplete_jackknife' in a,
'BCa acceleration and bias':all(x in u for x in ['den<=0','z0=z0','acceleration=acc','u <- u/scale']),'tail diagnostics':'ans$tail_expected <- n*min(probs[1],1-probs[2])' in a,'undefined parent gate':"ans$reason <- 'undefined_parent'" in a,
'derived attempt ledger':all(x in d for x in ['seq_len(boot$R)','solutions[[k]]','n_undefined_accepted','n_boundary','n_tied','conditional_on_defined','bootstrap_details']),'multiple roots preserved':'half_crossings=zz$half_crossings' in d and 'maximizer_upper' in a,'no scalar request handled':'No scalar quantities requested' in d,
'10 native tests':read('tests/testthat/test-bootstrap-intervals-06d.R').count('test_that(')==10,'33 independent references':len(v)==33 and all(x['status']=='PASS' for x in v),
'240 unique parents':len(f)==240 and len({(x['n'],x['dataset']) for x in f})==240,'95760 planned bootstrap refits':sum(int(x['n_attempted']) for x in f)==95760,'13200 jackknife deletions':sum(int(x['n_jackknife']) for x in f)==13200,
'2400 unique intervals':len(r)==2400 and len({(x['n'],x['dataset'],x['target'],x['method']) for x in r})==2400,'20 summary groups':len(s)==20 and all(int(x['datasets'])==120 for x in s),
'coverage reconciliation':all(abs(float(x['coverage_all'])-sum(int(y['covered']) for y in r if (y['n'],y['target'],y['method'])==(x['n'],x['target'],x['method']))/120)<1e-12 for x in s),
'2880 sensitivity attempts':len(t)==2880,'24 sensitivity groups':len(ts)==24,'sensitivity full draw baseline':all(float(x['median_max_endpoint_change'])==0 for x in ts if x['R']=='399'),'38 pending records':len(rows('06D_backlog_update.csv'))==38 and all(x['status'].startswith('OPEN') for x in rows('06D_backlog_update.csv'))}
for k,w in g.items():print('PASS' if w else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static conditions; R NOT RUN');assert all(g.values())
