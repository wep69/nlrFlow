from pathlib import Path
import csv,re,hashlib,sys,tarfile
p=Path(__file__).resolve().parents[1];m=p/'inst/metadata/observation_07D'
r=lambda x:(p/x).read_text(); rows=lambda x:list(csv.DictReader(x.open()))
c=rows(m/'07D_reference_checks.csv'); a=rows(m/'07D_reference_attempts.csv'); b=rows(m/'07D_backlog_update.csv')
g={'version':'Version: 0.7.0.9004\n' in r('DESCRIPTION'), 'citation version':'version: 0.7.0.9004\n' in r('CITATION.cff'), '90 exports':len(re.findall(r'^export\(',r('NAMESPACE'),re.M))==90,'74 blocks':len(rows(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,'61 reference checks':len(c)==61 and all(z['status']=='PASS' for z in c),'9 optimizer flags':len(a)==9 and all(z['optimizer_success']=='True' for z in a),'38 open backlog items':len(b)==38 and all(z['status'].startswith('OPEN') for z in b),'six test blocks prepared':r('tests/testthat/test-observation-contract-07d.R').count('test_that(')==6,'native not run':'NOT RUN here' in r('VALIDATION_07D.md'),'scale start ledger':'selected_attempt' in r('R/observation-contract.R'),'latent displacement':'latent_standardized' in r('R/phase-d-inference.R'),'truncation inclusion':'log_inclusion_probability' in r('R/phase-d-inference.R')}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={x.name.removeprefix('nlrFlow/'):t.extractfile(x).read() for x in t.getmembers() if x.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 g['07C archive exact manifest']=set(old)=={z['relative_path'] for z in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[z['relative_path']]).hexdigest()==z['sha256'] and len(old[z['relative_path']])==int(z['bytes']) for z in manifest)
 g['all previous files preserved']=all((p/k).is_file() for k in old)
 g['namespace byte-identical']=old['NAMESPACE']==(p/'NAMESPACE').read_bytes()
for k,v in g.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static conditions; native R NOT RUN')
assert all(g.values())
