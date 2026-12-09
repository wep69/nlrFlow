#!/usr/bin/env python3
"""03E source gates and archive checks; not R parsing or execution."""
from pathlib import Path
import csv,hashlib,re,sys,tarfile
p=Path(__file__).resolve().parents[1]
read=lambda f:(p/f).read_text(encoding='utf-8-sig')
sha=lambda b:hashlib.sha256(b).hexdigest()
rows=lambda f:list(csv.DictReader(read(f).splitlines()))
m=read('R/migration-contract.R');o=read('R/object-contract.R');v=read('R/validation-helpers.R');d=read('R/design-contract.R');t=read('tests/testthat/test-migration-contract-03e.R');ns=read('NAMESPACE')
checks={
'version':bool(re.search(r'^Version: 0\.4\.0$',read('DESCRIPTION'),re.M)),
'public migration API': 'export(nl_migrate_fit)' in ns and '\\usage{nl_migrate_fit(object)}' in read('man/nl_migrate_fit.Rd'),
'90 unique exports':len(set(re.findall(r'^export\((.*)\)',ns,re.M)))==len(re.findall(r'^export\((.*)\)',ns,re.M))==90,
'current schema recorded': 'object$provenance$object_schema <- 1L' in o and 'object$provenance$backend_sha256 <- digest::digest(object$backend_record' in o,
'legacy explicit gate':'Legacy fit: alignment is not established' in m and '.nl_check_object_schema(object)' in v,
'legacy allowlist':all(s in m for s in ['c("0.3.2.9003","0.3.2.9004")','c("nls","nlsLM","multistart")','Unsupported legacy schema or insufficient original evidence']),
'legacy sample proof':'c("full_input_nls","mapped_omission_nls")' in m and '.nl_check_provenance(object)' in m,
'legacy native convergence':'native <- .nl_fit_status(object$fit,object$engine)' in m and 'identical(native$state,"converged")' in m,
'legacy fit specification':'identical(sp$row_names,rownames(object$data))' in m and 'identical(sp$args$formula,object$formula)' in m,
'legacy external bindings gate':'Untracked formula bindings prevent migration' in m,
'legacy provenance retained':'.nl_stamp_fit(' not in m and '.nl_refit(' not in m and 'object$provenance$package_version <-' not in m and 'object$provenance$fit_id <-' not in m,
'backend schema, version and convergence checks':all(s in m for s in ['r$schema_version,1L','r$identity$version,p$backend_version','r$convergence,s$state','r$scientific_validation,"not_established"','p$R_version,R.version.string','.nl_backend_version(pkg)']),
'backend digest checked':'identical(p$backend_sha256,digest::digest(object$backend_record' in m,
'design inference gate preserved':'.nl_validate_nlrfit(object)' in d and 'Declared design: automatic inference/refitting is not supported' in d,
'Bayesian comparison gate preserved':'native brms likelihood-row identity' in read('R/advanced.R'),
'no automatic cache fit reuse':not any(re.search(r'\.nl_cache_(get|set|key)\(',q.read_text()) for q in (p/'R').glob('*.R') if q.name!='cache.R'),
'10 test blocks prepared':t.count('test_that(')==10,
'actual historical fixture script prepared':all(s in read('tools/validate_migration_03e.R') for s in ['"create","check"','library(nlrFlow,lib.loc=lib)','nl_migrate_fit(x$fits[[n]])','saveRDS','readRDS']),
'38 open traceability records':len(rows('inst/metadata/migration_03E/03E_backlog_status.csv'))==38 and all(r['03E_closure']=='OPEN; runtime NOT RUN' for r in rows('inst/metadata/migration_03E/03E_backlog_status.csv')),
'3 additional planned examples':len(rows('inst/metadata/migration_03E/03E_example_plan_addendum.csv'))==3,
'current source manifest':all(sha((p/r['relative_path']).read_bytes())==r['sha256'] and (p/r['relative_path']).stat().st_size==int(r['bytes']) for r in rows('inst/metadata/SOURCE_FILE_MANIFEST.csv')),
}
if len(sys.argv)>1:
    base=Path(sys.argv[1]);
    with tarfile.open(base) as z:old={a.name.split('/',1)[1]:z.extractfile(a).read() for a in z.getmembers() if a.isfile()}
    entries=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
    checks['03D exact manifest']=len(entries)==330 and set(old)=={r['relative_path'] for r in entries}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(sha(old[r['relative_path']])==r['sha256'] and len(old[r['relative_path']])==int(r['bytes']) for r in entries)
    protected=[k for k in old if k.startswith(('tests/','inst/extdata/','vignettes/','references/','data-raw/','inst/julia/'))]
    checks['protected previous files unchanged']=all((p/k).read_bytes()==old[k] for k in protected)
    oldexports=set(re.findall(rb'^export\((.*)\)',old['NAMESPACE'],re.M));newexports=set(re.findall(rb'^export\((.*)\)',(p/'NAMESPACE').read_bytes(),re.M))
    checks['89 old exports and one addition']=len(oldexports)==89 and newexports-oldexports=={b'nl_migrate_fit'} and oldexports<=newexports
    print('Protected previous files:',len(protected))
for k,v in checks.items():print('PASS' if v else 'FAIL',k)
print('R syntax, R tests, actual cross-version migration, Julia/PySR and scientific validation NOT RUN')
sys.exit(0 if all(checks.values()) else 1)
