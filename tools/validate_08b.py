from pathlib import Path
import csv,re,hashlib,sys,tarfile
p=Path(__file__).resolve().parents[1]; m=p/'inst/metadata/bayes_08B'; read=lambda f:(p/f).read_text(); rows=lambda f:list(csv.DictReader(f.open()))
src=read('R/advanced.R'); contract=read('R/bayes-diagnostic-contract.R'); checks=rows(m/'08B_reference_checks.csv'); oldback=rows(m/'08B_backlog_update.csv')
g={'version':'Version: 0.8.0.9002\n' in read('DESCRIPTION'),'citation version':'version: 0.8.0.9002\n' in read('CITATION.cff'),'90 exports':len(re.findall(r'^export\(',read('NAMESPACE'),re.M))==90,'74 blocks':len(rows(p/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'))==74,'28 reference checks':len(checks)==28 and all(z['status']=='PASS' for z in checks),'five energy scenarios':len({z['case'] for z in rows(m/'08B_energy_fixtures.csv')})==5,'four draw scenarios':len(rows(m/'08B_draw_fixtures.csv'))==6400 and len(rows(m/'08B_rhat_reference.csv'))==4,'38 open backlog items':len(oldback)==38 and all(z['status'].startswith('OPEN') for z in oldback),'five R blocks prepared':read('tests/testthat/test-bayes-diagnostic-contract-08b.R').count('test_that(')==5,'native not run':'Native R NOT RUN' in read('VALIDATION_08B.md'),'posterior direct dependency':'    posterior,' in read('DESCRIPTION'),'native rank/ESS/MCSE adapter':all('posterior::'+x in src for x in ['rhat','ess_bulk','ess_tail','mcse_mean','as_draws_array']),'native sampler and limit':'brms::nuts_params' in src and 'brms::control_params' in src,'PPC seed restoration':'.nl_with_seed(seed,brms::pp_check' in src,'missing not passed':"else if(unknown) 'incomplete'" in contract,'report integration':'.nl_bayes_diagnostic_table(object)' in read('R/reporting-teaching.R'),'manual arguments synchronized':all(x in read('man/nl_bayes_diagnose.Rd') for x in ['ess_threshold','ebfmi_threshold']) and 'seed = NULL' in read('man/nl_ppcheck.Rd')}
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={x.name.removeprefix('nlrFlow/'):t.extractfile(x).read() for x in t.getmembers() if x.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()))
 g['08A archive exact manifest']=set(old)=={z['relative_path'] for z in manifest}|{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[z['relative_path']]).hexdigest()==z['sha256'] and len(old[z['relative_path']])==int(z['bytes']) for z in manifest)
 g['all previous file paths preserved']=all((p/k).is_file() for k in old)
 g['namespace byte-identical']=old['NAMESPACE']==(p/'NAMESPACE').read_bytes()
 print('Previous files:',len(old))
for k,v in g.items(): print('PASS' if v else 'FAIL',k)
print(f'{sum(g.values())}/{len(g)} static conditions; native R NOT RUN')
assert all(g.values())
