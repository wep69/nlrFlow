from pathlib import Path
import re,csv
p=Path(__file__).resolve().parents[1]; m=p/'inst/metadata/mixed_07B'
r=lambda k:(p/k).read_text(); rows=lambda k:list(csv.DictReader((m/k).open()))
s=r('R/mixed-contract.R');a=r('R/advanced.R');pr=r('R/bootstrap-diagnostics.R');i=r('R/inference.R');v=rows('07B_reference_checks.csv');f=rows('07B_ml_attempts.csv')
g={
'version':'Version: 0.7.0.9002\n' in r('DESCRIPTION'),
'90 exports':len(re.findall(r'^export\(',r('NAMESPACE'),re.M))==90,
'native row identity':all(x in s for x in ['rownames(fv),rownames(d)','rownames(r),rownames(d)','rownames(f$groups),rownames(d)','y-fv[,j]','full_input_nlme','native_sha256']),
'fixed and random covariance distinct':all(x in s for x in ['nlme::fixef(f)','stats::vcov(f)','nlme::pdMatrix(z)*f$sigma^2','random_covariance=D']),
'warning guard':'backend_record$warnings' in s and 'returnObject' in s,
'group identification':'known fitted group identifiers' in s and 'rownames(re)' in s,
'mean scope':'constant fixed parameters and one grouping level' in s,
'formula validation':'Mixed formula does not reproduce backend fitted values' in s,
'GH rule':'sqrt(i)' in s and 'e$vectors[1L,]^2' in s,
'correlated draws':'Q$z%*%U' in s,
'no invalid nodes discarded':'no nodes discarded' in s,
'refinement':'order+2L' in s and 'error>1e-5' in s,
'heterogeneity separately':'between_group_sd' in s,
'explicit targets':'Specify mixed_target explicitly' in pr,
'mean-only intervals':'Conditional prediction intervals require' in s and 'not new-observation intervals' in s,
'fixed Wald':'NLME native fixed-effect Wald normal' in i,
'SAEM constructor names':'name.modpar=parameter_names' in a and 'colnames(psi0) <- parameter_names' in a,
'SAEM options separated':'model_options=list()' in a and 'data_options=list()' in a and 'save=FALSE,save.graphs=FALSE' in a,
'SAEM row scope':'full_input_saemix_order' in s and 'identical(dat,object$data)' in s,
'SAEM stored targets':all(x in s for x in ['zero="ppred"','marginal="ypred"','conditional="ipred"','conditional_mean="icpred"']),
'9 prepared tests':r('tests/testthat/test-mixed-contract-07b.R').count('test_that(')==9,
'218 independent checks':len(v)==218 and all(x['status']=='PASS' for x in v),
'40 recorded fits':len(f)==40 and sum(x['rank_one_success']=='True' for x in f)==40 and sum(x['dense_success']=='True' for x in f)==39,
'38 pending records':len(rows('07B_backlog_update.csv'))==38 and all(x['status'].startswith('OPEN') for x in rows('07B_backlog_update.csv')),
'R pending':'NOT RUN' in r('VALIDATION_07B.md')}
for k,x in g.items():print('PASS' if x else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} conditions; R NOT RUN');assert all(g.values())
