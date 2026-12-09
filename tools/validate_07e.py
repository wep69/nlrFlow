from pathlib import Path
import csv,re,hashlib,sys,tarfile
p=Path(__file__).resolve().parents[1]; m=p/'inst/metadata/state_space_07E'; read=lambda f:(p/f).read_text(); rows=lambda f:list(csv.DictReader(f.open()))
c=rows(m/'07E_reference_checks.csv'); d=rows(m/'07E_reference_data.csv'); b=rows(m/'07E_backlog_update.csv'); src=read('R/phase-d-design-dynamics.R'); contract=read('R/state-space-contract.R')
g={'version':'Version: 0.8.0\n' in read('DESCRIPTION'),'citation version':'version: 0.8.0\n' in read('CITATION.cff'),'90 exports':len(re.findall(r'^export\(',read('NAMESPACE'),re.M))==90,'74 blocks':len(rows(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,'51 independent checks':len(c)==51 and all(z['status']=='PASS' for z in c),'120 fixture rows':len(d)==120 and len({z['case'] for z in d})==6,'38 open backlog items':len(b)==38 and all(z['status'].startswith('OPEN') for z in b),'five R test blocks prepared':read('tests/testthat/test-state-space-contract-07e.R').count('test_that(')==5,'native not run':'Native R NOT RUN' in read('VALIDATION_07E.md'),'time contract':'.nl_ss_data(data)' in src and 'diff(data$t)<=0' in contract,'fixed parameter documented':'fixed_parameters' in read('man/nl_error_decompose.Rd'),'three state-space examples':len(re.findall(r'fit[123] <- nl_state_space',read('man/nl_state_space.Rd')))==3,'three decomposition examples':read('man/nl_error_decompose.Rd').count('nl_error_decompose(')==4,'reference and backend kept distinct':'.nl_ss_ou_reference' not in src and '.nl_ss_ou_reference' in read('tools/benchmark_state_space_07e.R')}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={x.name.removeprefix('nlrFlow/'):t.extractfile(x).read() for x in t.getmembers() if x.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 g['07D archive exact manifest']=set(old)=={z['relative_path'] for z in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[z['relative_path']]).hexdigest()==z['sha256'] and len(old[z['relative_path']])==int(z['bytes']) for z in manifest)
 g['all previous file paths preserved']=all((p/k).is_file() for k in old)
 g['namespace byte-identical']=old['NAMESPACE']==(p/'NAMESPACE').read_bytes()
 print('Previous files:',len(old))
for k,v in g.items():print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static conditions; native R NOT RUN')
assert all(g.values())
