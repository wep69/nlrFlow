#!/usr/bin/env python3
"""Static gates and exact preservation audit; no execution of R."""
from pathlib import Path
import csv,hashlib,re,sys,tarfile
p=Path(__file__).resolve().parents[1]; read=lambda n:(p/n).read_text(); c=read('R/contrast-contract.R'); d=read('R/contrasts-derived.R'); v=read('R/covariance-contract.R'); meta=p/'inst/metadata/inference_05B'
def rows(n):return list(csv.DictReader((meta/n).open()))
gates={
 'version':bool(re.search(r'^Version: 0\.5\.0\.9002$',read('DESCRIPTION'),re.M)),
 '90 exports':len(re.findall(r'^export\(',read('NAMESPACE'),re.M))==90,
 'linear named alignment':all(x in c for x in ['M[,cn] <- L','anyDuplicated(cn)','names(b)']),
 'functional two step and sided derivative':all(x in c for x in ['grad(1e-6)','grad(5e-7)','abs(a-c)','Analytic functional gradient disagrees']),
 'covariance pushforward':"D <- J %*% cv$matrix %*% t(J)" in c,
 'method specific df and null':all(x in c for x in ['df <- cv$reference_df','(est-null)/se','stats::pt']),
 'multiplicity and finite intervals':all(x in c for x in ['stats::p.adjust(p,method=adjust,n=length(est))','1-(1-level)/(2*length(est))','bonferroni_lower']),
 'joint full rank gate':all(x in c for x in ['rank deficient; supply independent contrasts','stats::pf(F,q,df','tcrossprod(se)']),
 'undefined zero variance':all(x in c for x in ['ifelse(se>0','if(any(se==0))','NA_real_']),
 'same fit paired curve':all(x in d for x in ['.nl_prediction_draw(reduced,newdata,b)-.nl_prediction_draw(reduced,reference,b)','Finite paired grid','nl_lrt(reduced,full,TRUE)']),
 'pair support':all(x in c for x in ['nrow(newdata)!=nrow(reference)','marginal estimation support','observed','identical(class(a),class(x))']),
 'design opt-in and sample gate':all(x in c for x in ['design_confirmed=TRUE','.nl_require_sample(object,full=TRUE)','declared_resampling_units','anyDuplicated(k$experimental_unit)']),
 'DBC group exact and align':all(x in c for x in ['setequal(s$resampling_unit,s$block)','CR0','CR1']) and 'design_policy$groups[s$used_rows]' in v,
 'other operations still default blocked':'.nl_require_design_adapter(object); NULL' in v and '.nl_covariance_report(object,match.arg(type),cluster)' in v,
 'explicit mean specification':all(x in c for x in ['all(c(s$treatment,s$block) %in% rhs)','d$assignment']),
 'design scope eight types':len(rows('05B_design_policy.csv'))==8 and sum(r['contrast_policy']=='conditional' for r in rows('05B_design_policy.csv'))==3,
 'Bayes options separated':'New frequentist contrast options are not supported for brms' in d,
 'reference checks':len(rows('05B_reference_checks.csv'))==79 and all(r['status']=='PASS' for r in rows('05B_reference_checks.csv')),
 '11 new R tests':read('tests/testthat/test-contrast-contract-05b.R').count('test_that(')==11,
 '38 open records':len(rows('05B_backlog_update.csv'))==38 and all(r['status'].startswith('OPEN') for r in rows('05B_backlog_update.csv')),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t: old={m.name.split('/',1)[1]:t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
 m=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()));keys=set(old)-{'inst/metadata/SOURCE_FILE_MANIFEST.csv'}
 gates['05A exact manifest']=len(m)==399 and {x['relative_path'] for x in m}==keys and all(hashlib.sha256(old[x['relative_path']]).hexdigest()==x['sha256'] and len(old[x['relative_path']])==int(x['bytes']) for x in m)
 allowed={'R/covariance-contract.R','R/contrasts-derived.R','man/nl_contrast.Rd','man/nl_curve_test.Rd'}
 protected=[k for k in old if (k.startswith(('R/','man/','inst/extdata/','vignettes/','inst/julia/','references/','tests/testthat/','data-raw/')) or k=='NAMESPACE') and k not in allowed]
 gates['protected previous files']=all((p/k).read_bytes()==old[k] for k in protected)
 print('Protected previous files:',len(protected))
for k,vv in gates.items():print('PASS' if vv else 'FAIL',k)
print(f'{sum(gates.values())}/{len(gates)} static gates. R NOT RUN.')
assert all(gates.values())
