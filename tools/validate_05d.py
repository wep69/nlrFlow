#!/usr/bin/env python3
"""Static gates only; no R execution."""
from pathlib import Path
import csv,re,sys,hashlib,tarfile
p=Path(__file__).resolve().parents[1];read=lambda n:(p/n).read_text();r=read('R/prediction-contract.R');b=read('R/bootstrap-diagnostics.R');d=read('R/contrasts-derived.R');meta=p/'inst/metadata/inference_05D'
rows=lambda n:list(csv.DictReader((meta/n).open()))
g={'version':'Version: 0.5.0.9004' in read('DESCRIPTION'),'90 exports':len(re.findall(r'^export\(',read('NAMESPACE'),re.M))==90,
'legacy simulation default':'method=c("simulation","delta")' in b and '.nl_boot_draws(object,boot)' in b,
'covariance adapter':'.nl_covariance_report(object,covariance,cluster,design_confirmed)' in b,
'mean gradient checked':'.nl_contrast_function(function(b) .nl_prediction_draw' in b,
'covariance scaling':all(x in r for x in ['tcrossprod(scale[active])','.nl_covariance_root(C','rowSums((sweep(J']),
'future variance separate':all(x in r for x in ['meanvar + if(is.null(future))','weighted_residual^2','cv$residual_df/w']),
'HC future variance explicit':'HC prediction needs explicit new_variance' in r,
'cluster/design prediction blocked':"cv$type%in%c('CR0','CR1')||!is.null(object$design)" in r,
'weighted future scale':all(x in r for x in ['inverse_variance','Supply prediction_weights','.nl_positive_weights(w,nrow(dat))']),
'pointwise and finite grid critical values':all(x in r for x in ['stats::qt((1+level)/2,df)','stats::qt(1-(1-level)/(2*m),df)','sqrt(cv$p*stats::qf(level,cv$p,df))']),
'Scheffe model-only':'adjust=="scheffe" && covariance!="model"' in b,
'log mean only':all(x in r for x in ['!is.null(future)||any(est<=0)','exp(log(est)-crit*se/est)','Log interval underflow']),
'finite support':all(x in r for x in ['s$used_rows','Unknown or incompatible categorical','Prediction outside marginal estimation support']),
'uncertainty evidence':all(x in b for x in ['zero_local_variance','extrapolated_rows','n_attempted=attempted','scientific_validation="not_established"']),
'derived delta scope':all(x in d for x in ['uncertainty=c("default","delta")','ED must be unique and strictly interior','No smooth derived delta adapter','.nl_delta_limits(g$estimate,g$J,cv,level)']),
'77 independent references':len(rows('05D_reference_checks.csv'))==77 and all(z['status']=='PASS' for z in rows('05D_reference_checks.csv')),
'10 prepared tests':read('tests/testthat/test-prediction-contract-05d.R').count('test_that(')==10,
'38 open records':len(rows('05D_backlog_update.csv'))==38 and all(z['status'].startswith('OPEN') for z in rows('05D_backlog_update.csv'))}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={m.name.split('/',1)[1]:t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()));g['05C exact manifest']=len(manifest)==420 and {z['relative_path'] for z in manifest}==set(old)-{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[z['relative_path']]).hexdigest()==z['sha256'] and len(old[z['relative_path']])==int(z['bytes']) for z in manifest)
 allowed={'R/bootstrap-diagnostics.R','R/contrasts-derived.R','man/nl_predict.Rd','man/nl_derive.Rd'}
 protected=[k for k in old if (k.startswith(('R/','man/','tests/testthat/','inst/extdata/','vignettes/','inst/julia/','references/','data-raw/')) or k=='NAMESPACE') and k not in allowed]
 g['previous protected files']=all((p/k).read_bytes()==old[k] for k in protected);print('Protected previous files:',len(protected))
for k,v in g.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} gates; R NOT RUN');assert all(g.values())
