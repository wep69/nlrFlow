#!/usr/bin/env python3
from pathlib import Path
import csv,re,math,sys,hashlib,tarfile
p=Path(__file__).resolve().parents[1];r=p/'inst/benchmarks/04E';meta=p/'inst/metadata/benchmark_04E';read=lambda d,n:list(csv.DictReader((d/n).open()));c=read(r,'nist_cases.csv');d=read(r,'nist_observations.csv');a=read(r,'nist_parameters.csv');z=read(r,'04E_certification_checks.csv');b=read(r,'04E_scipy_attempts.csv');syn=read(r,'synthetic_observations.csv');ref=read(r,'04E_synthetic_reference.csv');cat=read(meta,'04E_nist_catalog.csv');back=read(meta,'04E_backlog_update.csv');runner=(p/'tools/benchmark_04e.R').read_text();tests=(p/'tests/testthat/test-nist-benchmarks-04e.R').read_text();checks={
'version':bool(re.search(r'^Version: 0\.5\.0$',(p/'DESCRIPTION').read_text(),re.M)),
'6 selected of 27':len(c)==6 and len(cat)==27 and len({x['case'] for x in cat})==27 and sum(x['status'].startswith('FIXTURE') for x in cat)==6,
'93 ordered rows':len(d)==93 and all([int(x['row']) for x in d if x['case']==y['case']]==list(range(1,int(y['n'])+1)) for y in c),
'parameter counts and df':all(len([x for x in a if x['case']==y['case']])==int(y['p']) and int(y['n'])-int(y['p'])==int(y['df']) for y in c),
'Rat43 discrepancy documented':any(y['case']=='Rat43' and y['ascii_df']=='9' and y['df']=='11' for y in c),
'18 certification checks':len(z)==18 and all(x['status']=='PASS' for x in z),
'24 attempts and failure retained':len(b)==24 and len({(x['case'],x['method'],x['start']) for x in b})==24 and sum(x['status']=='MATCH' for x in b)==23 and any(x['case']=='BoxBOD' and x['method']=='lm' and x['start']=='start1' and x['status']=='MISMATCH' for x in b),
'2 synthetic references':len(syn)==120 and len(ref)==2 and all(math.isfinite(float(x['rss'])) and float(x['rss'])>0 for x in ref),
'native comparison and transformed covariance':all(x in runner for x in ['direct_','nlrFlow_formula_','nlrFlow_registry_','J%*%V%*%t(J)','nlrFlow_search_','nlraa::SSlinp','soiltestcorr::linear_plateau','drc::LL.4','drc::ED']),
'failure and skip states':all(x in runner for x in ['SKIP_DEPENDENCY','MISMATCH','AGREEMENT_CONVERGENCE_UNKNOWN','required$status','search_reports.rds']),
'five new tests':tests.count('test_that(')==5,
'90 exports preserved':len(re.findall(r'^export\(',(p/'NAMESPACE').read_text(),re.M))==90,
'38 open records':len(back)==38 and all(x['status'].startswith('OPEN') for x in back),
}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={m.name.split('/',1)[1]:t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
 om=read(Path(sys.argv[1]).parent/'nlrFlow_04D','SOURCE_FILE_MANIFEST.csv')
 checks['prior manifest verified']=len(om)==369 and all(hashlib.sha256(old[x['relative_path']]).hexdigest()==x['sha256'] and len(old[x['relative_path']])==int(x['bytes']) for x in om)
 protected=[k for k in old if k.startswith(('R/','man/','inst/extdata/','vignettes/','inst/julia/','references/','tests/testthat/','data-raw/')) or k=='NAMESPACE']
 checks['protected previous scientific files unchanged']=all((p/k).read_bytes()==old[k] for k in protected)
for k,v in checks.items(): print('PASS' if v else 'FAIL',k)
print(sum(checks.values()),'/',len(checks),'checks. R NOT RUN.')
assert all(checks.values())
