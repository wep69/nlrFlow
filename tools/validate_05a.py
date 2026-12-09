#!/usr/bin/env python3
from pathlib import Path
import csv,re,sys,hashlib,tarfile
p=Path(__file__).resolve().parents[1];s=(p/'R/covariance-contract.R').read_text();inf=(p/'R/inference.R').read_text();u=(p/'R/uncertainty-contract.R').read_text();r=p/'inst/metadata/inference_05A';read=lambda n:list(csv.DictReader((r/n).open()));checks=read('05A_reference_checks.csv');policy=read('05A_backend_covariance_policy.csv');back=read('05A_backlog_update.csv')
gates={
 'version':bool(re.search(r'^Version: 0\.5\.0\.9001$',(p/'DESCRIPTION').read_text(),re.M)),
 '90 exports':len(re.findall(r'^export\(',(p/'NAMESPACE').read_text(),re.M))==90,
 'seven methods':all(x in s for x in ['"model"','"HC0"','"HC1"','"HC2"','"HC3"','"CR0"','"CR1"']),
 'sample and engine gates':all(x in s for x in ['.nl_require_design_adapter(object)','.nl_require_sample(object)','"nls","nlsLM","multistart"','"converged"','Untracked formula bindings']),
 'weighted gradient verification':all(x in s for x in ['object$fit$m$gradient()','Jref[,names(b),drop=FALSE]*sqrt(w)','r$weighted_residual','Native weighted Jacobian disagrees']),
 'scaled SVD and rank gate':all(x in s for x in ['.nl_jacobian_geometry(J,tol)','g$rank!=p','svd(g$scaled_jacobian','g$column_norms','rowSums(s$u^2)']),
 'native covariance and df check':all(x in s for x in ['stats::df.residual(object$fit)','stats::vcov(object$fit)','Native covariance disagrees','native[names(b),names(b),drop=FALSE]']),
 'HC leverage and factors':all(x in s for x in ['1-h<=1e-8','HC2=z/sqrt(1-h)','HC3=z/(1-h)','n/(n-p)']),
 'CR score aggregation and factors':all(x in s for x in ['rowsum(t(sweep(A,2,z,"*"))','(G/(G-1))*((n-1)/(n-p))','G<=p','G-1L','G<20L']),
 'boundary and stationarity gates':all(x in s for x in ['margin/scale<=1e-6','bd$near_boundary','coupled scientific boundary','g$stationarity>1e-3']),
 'explicit group column and no unused cluster':all(x in s for x in ['cluster %in% names(dat)','cluster is only used with CR0 or CR1']),
 'Wald route and df':all(x in inf for x in ['.nl_covariance_report(object,covariance,cluster)','df <- cv$reference_df','covariance=covariance','only for Wald intervals']),
 'internal covariance routed':'.nl_covariance_report(object,"model")$matrix' in u,
 'single S3 definition':sum(len(re.findall(r'^vcov\.nlrfit\s*<-',f.read_text(),re.M)) for f in (p/'R').glob('*.R'))==1,
 '18 backend policy records':len(policy)==18 and len(set(x['engine'] for x in policy))==18 and sum(x['policy']=='local_NLS_contract_conditional' for x in policy)==3 and all(x['scientific_validation']=='not_established' for x in policy),
 'doctor exposure':'covariance_policy=.nl_covariance_policy()' in (p/'R/reporting-teaching.R').read_text(),
 '100 independent reference checks':len(checks)==100 and all(x['status']=='PASS' for x in checks),
 '11 prepared R tests':(p/'tests/testthat/test-covariance-contract-05a.R').read_text().count('test_that(')==11,
 '38 open backlog records':len(back)==38 and all(x['status'].startswith('OPEN') for x in back),
 'S3 and Wald documentation':all(x in (p/'man/vcov.nlrfit.Rd').read_text() and x in (p/'man/nl_confint.Rd').read_text() for x in ['HC3','CR1','cluster']),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={m.name.split('/',1)[1]:t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
 m=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 gates['previous manifest verified']=len(m)==387 and all(hashlib.sha256(old[x['relative_path']]).hexdigest()==x['sha256'] and len(old[x['relative_path']])==int(x['bytes']) for x in m)
 allowed={'R/methods.R','R/inference.R','R/uncertainty-contract.R','R/reporting-teaching.R','man/nl_confint.Rd','man/nl_doctor.Rd'}
 protected=[k for k in old if (k.startswith(('R/','man/','inst/extdata/','vignettes/','inst/julia/','references/','tests/testthat/','data-raw/')) or k=='NAMESPACE') and k not in allowed]
 gates['prior protected files unchanged']=all((p/k).read_bytes()==old[k] for k in protected)
 print('Protected files:',len(protected))
for k,v in gates.items(): print('PASS' if v else 'FAIL',k)
print(f'{sum(gates.values())}/{len(gates)} static gates. R NOT RUN.')
assert all(gates.values())
