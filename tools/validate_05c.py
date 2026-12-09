#!/usr/bin/env python3
"""Static regression gates only; R not executed."""
from pathlib import Path
import csv,re,hashlib,tarfile,sys
p=Path(__file__).resolve().parents[1]; read=lambda n:(p/n).read_text(); r=read('R/profile-contract.R'); b=read('R/bootstrap-diagnostics.R'); i=read('R/inference.R');meta=p/'inst/metadata/inference_05C'
def rows(n):return list(csv.DictReader((meta/n).open()))
g={
'version':'Version: 0.5.0.9003' in read('DESCRIPTION'),
'90 exports':len(re.findall(r'^export\(',read('NAMESPACE'),re.M))==90,
'baseline covariance and sample':all(x in r for x in ['.nl_covariance_report(object,"model")','.nl_require_sample(object)','.nl_response_column(object)','ratio(b),1']),
'finite bounds blocked':'Explicit optimizer bounds need a dedicated constrained profile adapter' in r,
'conditional nuisance parameters':all(x in r for x in ['free <- setdiff(names(b),names(fixed))','ctx$scale[free]*z','method="BFGS"','gradient=grad','attempts=attempts']),
'conditional failure and parent failure':all(x in r for x in ['conditional_failure','better_unverified_attempt','better_than_parent','parent_not_minimum']),
'LR and degrees':all(x in r for x in ['ctx$n*log(pmax(ratio[ok],1))','stats::qchisq(level,length(grid))','df_interest=length(grid)']),
'one or two axes and grid cap':all(x in r for x in ['length(grid)>2L','prod(lengths(grid))>2500L','c(grid[[nm]],b[[nm]])']),
'grid intervals conservative':all(x in r for x in ['disconnected_or_missing_component','grid_limit_not_interval_endpoint','lower_bracket','upper_bracket','interpolated_local_grid_interval']),
'profile API optional':all(x in i for x in ['profile_grid=NULL','.nl_profile_interval','no Wald substitution performed','.nl_profile_context(object)']) and 'profile=profile' in b,
'weighted SVD curvature':all(x in r for x in ['svd(g$scaled_jacobian','crossprod(L,matrix(H[i,,],p,p)%*%L)','T <- s$u %*% crossprod(s$u,B)','N <- B-T','p*(p+2)']),
'curvature scaling and threshold':all(x in r for x in ['sigma*sqrt(p)','sqrt(ctx$rss/ctx$df)','1/sqrt(stats::qf(level,p,ctx$df))']),
'curvature step comparison':all(x in r for x in ['hessian(step/2)','0.02*pmax','Nonsmooth plateau models']),
'legacy curvature retained':'IPEC::curvIPEC' in b and 'curvature_engine=="local"' in b,
'52 independent references':len(rows('05C_reference_checks.csv'))==52 and all(z['status']=='PASS' for z in rows('05C_reference_checks.csv')),
'10 prepared R tests':read('tests/testthat/test-profile-contract-05c.R').count('test_that(')==10,
'38 open records':len(rows('05C_backlog_update.csv'))==38 and all(z['status'].startswith('OPEN') for z in rows('05C_backlog_update.csv')),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={m.name.split('/',1)[1]:t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()));g['05B exact manifest']=len(manifest)==410 and {z['relative_path'] for z in manifest}==set(old)-{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[z['relative_path']]).hexdigest()==z['sha256'] and len(old[z['relative_path']])==int(z['bytes']) for z in manifest)
 allowed={'R/inference.R','R/bootstrap-diagnostics.R','man/nl_confint.Rd','man/nl_curvature.Rd','man/nl_identify.Rd'}
 protected=[k for k in old if (k.startswith(('R/','man/','tests/testthat/','inst/extdata/','vignettes/','inst/julia/','references/','data-raw/')) or k=='NAMESPACE') and k not in allowed]
 g['previous protected files']=all((p/k).read_bytes()==old[k] for k in protected); print('Protected previous files:',len(protected))
for k,v in g.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} gates; R NOT RUN');assert all(g.values())
