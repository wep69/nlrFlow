from pathlib import Path
import csv,re,hashlib,sys,tarfile
p=Path(__file__).resolve().parents[1]; m=p/'inst/metadata/bayes_08A'; read=lambda f:(p/f).read_text(); rows=lambda f:list(csv.DictReader(f.open()))
c=rows(m/'08A_reference_checks.csv'); d=rows(m/'08A_transform_fixtures.csv'); q=rows(m/'08A_conjugate_fixtures.csv'); b=rows(m/'08A_backlog_update.csv'); src=read('R/advanced.R'); contract=read('R/bayes-prior-contract.R')
g={'version':'Version: 0.8.0.9001\n' in read('DESCRIPTION'),'citation version':'version: 0.8.0.9001\n' in read('CITATION.cff'),'90 exports':len(re.findall(r'^export\(',read('NAMESPACE'),re.M))==90,'74 blocks':len(rows(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,'53 reference checks':len(c)==53 and all(z['status']=='PASS' for z in c),'27 transform fixtures':len(d)==27 and len({z['type'] for z in d})==3,'three conjugate cases':len(q)==10 and len({z['case'] for z in q})==3,'38 open backlog items':len(b)==38 and all(z['status'].startswith('OPEN') for z in b),'five R test blocks prepared':read('tests/testthat/test-bayes-prior-contract-08a.R').count('test_that(')==5,'native not run':'Native R NOT RUN' in read('VALIDATION_08A.md'),'native prior resolver and postfit table':'brms::validate_prior' in src and 'brms::prior_summary' in src,'prior-only guard':'identical(mode,"only")' in contract,'prior NULL default synchronized':'function(formula,data,prior=NULL' in src and 'prior = NULL' in read('man/nl_bayes.Rd'),'three full examples':len(re.findall(r'fit[123] <- nl_bayes\(',read('man/nl_bayes.Rd')))==3,'no automatic correction':'.nl_bayes_pullback(' not in src,'no additional export':'export(.nl_bayes_map)' not in read('NAMESPACE')}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={x.name.removeprefix('nlrFlow/'):t.extractfile(x).read() for x in t.getmembers() if x.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 g['07E archive exact manifest']=set(old)=={z['relative_path'] for z in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[z['relative_path']]).hexdigest()==z['sha256'] and len(old[z['relative_path']])==int(z['bytes']) for z in manifest)
 g['all previous file paths preserved']=all((p/k).is_file() for k in old)
 g['namespace byte-identical']=old['NAMESPACE']==(p/'NAMESPACE').read_bytes()
 print('Previous files:',len(old))
for k,v in g.items(): print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static conditions; native R NOT RUN')
assert all(g.values())
