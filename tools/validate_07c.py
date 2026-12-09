from pathlib import Path
import csv,re,hashlib,sys,tarfile
p=Path(__file__).resolve().parents[1];m=p/'inst/metadata/quantile_07C'
r=lambda x:(p/x).read_text();rows=lambda x:list(csv.DictReader(x.open()))
a=rows(m/'07C_reference_attempts.csv');c=rows(m/'07C_reference_checks.csv')
g={'version':'Version: 0.7.0.9003\n' in r('DESCRIPTION'),
   '90 exports':len(re.findall(r'^export\(',r('NAMESPACE'),re.M))==90,
   '132 reference checks':len(c)==132 and all(x['status']=='PASS' for x in c),
   '45 attempts / 3 flagged':len(a)==45 and sum(x['optimizer_success']=='True' for x in a)==42,
   '38 unresolved':len(rows(m/'07C_backlog_update.csv'))==38 and all(x['status'].startswith('OPEN') for x in rows(m/'07C_backlog_update.csv')),
   '7 native tests prepared':r('tests/testthat/test-quantile-contract-07c.R').count('test_that(')==7,
   'native R not run':'NOT RUN here' in r('VALIDATION_07C.md'),
   'stable loss':'log1p(exp(-abs(u)/delta))' in r('R/phase-d-inference.R'),
   'penalty separated':'objective_components' in r('R/phase-d-inference.R'),
   'target labels':'attr(ans,"estimand")' in r('R/bootstrap-diagnostics.R'),
   'native fit status guarded':'nlrob native status' in r('R/fit-specification.R'),
   'native quantile identity':'Native quantile identity/order' in r('R/phase-d-inference.R'),
   'Gaussian likelihood blocked':r('R/methods.R').count('No comparable Gaussian likelihood')==3}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:
  old={x.name.removeprefix('nlrFlow/'):t.extractfile(x).read() for x in t.getmembers() if x.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 g['07B archive exact manifest']=set(old)=={z['relative_path'] for z in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[z['relative_path']]).hexdigest()==z['sha256'] and len(old[z['relative_path']])==int(z['bytes']) for z in manifest)
 g['all prior files retained']=all((p/k).is_file() for k in old)
 g['namespace byte-identical']=old['NAMESPACE']==(p/'NAMESPACE').read_bytes()
for k,v in g.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static conditions; R NOT RUN')
assert all(g.values())
