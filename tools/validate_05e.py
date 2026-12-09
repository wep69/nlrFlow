#!/usr/bin/env python3
"""Verify source integration and reference accounting; not R execution."""
from pathlib import Path
import csv,gzip,hashlib,tarfile,re,sys,math
p=Path(__file__).resolve().parents[1];meta=p/'inst/metadata/inference_05E';root=p/'inst/benchmarks/05E'
read=lambda f:list(csv.DictReader(f.open()))
summary=read(meta/'05E_coverage_summary.csv');scenarios=read(meta/'05E_scenarios.csv');backlog=read(meta/'05E_backlog_update.csv')
with gzip.open(root/'simulation_data.csv.gz','rt') as f:d=list(csv.DictReader(f))
with gzip.open(root/'simulation_targets.csv.gz','rt') as f:z=list(csv.DictReader(f))
keys={(a['scenario'],a['rep']) for a in d};targets={(a['scenario'],a['rep'],a['grid_index']) for a in z}; rows={(a['scenario'],a['rep'],a['row']) for a in d}
gates={'version':'Version: 0.6.0\n' in (p/'DESCRIPTION').read_text(),'90 exports':len(re.findall(r'^export\(', (p/'NAMESPACE').read_text(),re.M))==90,'six scenarios':len(scenarios)==6,'1800 fits':len(keys)==1800,'102000 observations':len(d)==102000 and len(rows)==len(d),'16200 target rows':len(z)==16200 and len(targets)==len(z),'truth verified':all(math.isclose(float(a['truth']),10*float(a['x'])/(3+float(a['x'])),rel_tol=1e-12) for a in z),'115 summary cells':len(summary)==115 and len({(a['scenario'],a['covariance'],a['target']) for a in summary})==115,'34500 interval attempts':sum(int(a['attempted']) for a in summary)==34500,'all denominators':all(int(a['attempted'])==300 and int(a['valid'])+int(a['failed'])==300 and 0<=int(a['covered'])<=int(a['valid']) and math.isclose(float(a['coverage_all_attempts']),int(a['covered'])/300,abs_tol=1e-12) for a in summary),'2215 unavailable':sum(int(a['failed']) for a in summary)==2215,'38 open backlog':len(backlog)==38 and all(a['status'].startswith('OPEN') for a in backlog),'three native tests':(p/'tests/testthat/test-coverage-fixtures-05e.R').read_text().count('test_that(')==3,'native replay driver':(p/'tools/benchmark_coverage_05e.R').exists(),'R not run':'NOT RUN' in (p/'VALIDATION_05E.md').read_text()}
# 30+100+60+60+60+30=340 times 300
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as t:old={m.name.split('/',1)[1]:t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
 manifest=list(csv.DictReader(old['inst/metadata/SOURCE_FILE_MANIFEST.csv'].decode().splitlines()));gates['05D exact manifest']=len(manifest)==430 and {a['relative_path'] for a in manifest}==set(old)-{'inst/metadata/SOURCE_FILE_MANIFEST.csv'} and all(hashlib.sha256(old[a['relative_path']]).hexdigest()==a['sha256'] and len(old[a['relative_path']])==int(a['bytes']) for a in manifest)
 protected=[k for k in old if k.startswith(('R/','man/','tests/testthat/','inst/extdata/','vignettes/','inst/julia/','references/','data-raw/')) or k=='NAMESPACE'];gates['protected previous files']=all((p/k).read_bytes()==old[k] for k in protected);print('Protected previous files:',len(protected))
for k,v in gates.items():print('PASS' if v else 'FAIL',k)
print(sum(gates.values()),'/',len(gates),'gates; R NOT RUN');assert all(gates.values())
