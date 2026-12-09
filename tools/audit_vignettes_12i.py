#!/usr/bin/env python3
"""Static editorial audit versus the 12H-R2 archive. Not an R/Pandoc parser."""
from pathlib import Path
import csv,re,sys,tarfile,hashlib,json
root=Path(__file__).resolve().parents[1]; out=root/'inst/metadata/editorial_12I';out.mkdir(parents=True,exist_ok=True)
with tarfile.open(sys.argv[1]) as t:old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
rel='vignettes/v42-getting-started-tutorial.Rmd';s=(root/rel).read_text(); checks=[]
def check(label,value):checks.append((label,bool(value)))
def read(name):return list(csv.DictReader((out/name).open()))
def write(name,rows):
 with (out/name).open('w',newline='',encoding='utf-8') as f:
  w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def stats(s):
 body=s.split('---',2)[-1]; prose=re.sub(r'(?ms)^```.*?^```[^\n]*','',body);prose=re.sub(r'(?m)^\|.*$','',prose).split('## Selected references')[0];return len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',prose)),re.findall(r'(?ms)^```\{r([^\n]*)\}\n(.*?)^```\s*$',body)
before,bc=stats(old[rel].decode());after,ac=stats(s)
exports={x.strip('"') for x in re.findall(r'^export\(([^)]+)\)',(root/'NAMESPACE').read_text(),re.M)}
labels=[h.strip().split(',')[0].strip() for h,c in ac]
check('baseline file count',len(old)==1106)
check('previous files retained',all((root/k).is_file() for k in old))
for prefix in ['R/','man/','inst/julia/','inst/extdata/','tests/','data/','tools/','inst/metadata/validation_','inst/metadata/editorial_12H_R2/']:
 check(prefix+' previous files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith(prefix)))
check('47 other vignettes and bibliography unchanged',all((root/k).read_bytes()==v for k,v in old.items() if k.startswith('vignettes/') and k!=rel))
check('48 vignettes',len(list((root/'vignettes').glob('*.Rmd')))==48)
check('124 Rd files',len(list((root/'man').glob('*.Rd')))==124)
check('100 exports unchanged',len(exports)==100 and (root/'NAMESPACE').read_bytes()==old['NAMESPACE'])
check('block registry unchanged',(root/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'])
check('version metadata matches',all('0.12.0.9015' in (root/p).read_text() for p in ['DESCRIPTION','CITATION.cff','inst/CITATION']))
check('14 numbered chapters',re.findall(r'(?m)^# (\d+)\.',s)==list(map(str,range(1,15))))
check('8000–10000 lexical words excluding references',8000<=after<=10000)
check('balanced R fences',len(re.findall(r'(?m)^```',s))==2*len(ac))
check('33 chunks',len(ac)==33)
check('unique nonempty labels',len(set(labels))==len(ac) and all(labels))
check('11 disabled chunks',sum(bool(re.search(r'eval\s*=\s*FALSE',h)) for h,c in ac)==11)
check('R calls exported',set(re.findall(r'\b(nl_[a-z_]+)\s*\(', '\n'.join(c for h,c in ac)))<=exports)
check('load package and YAML metadata','library(nlrFlow)' in s and '%\\VignetteIndexEntry{' in s)
check('no unfilled map placeholders',not re.search(r'<!-- .*_MAP -->',s))
models=set(re.findall(r'^    ([a-z_0-9]+) = list\(category=',(root/'R/model-registry.R').read_text(),re.M))
index=set(re.findall(r'^\| `([a-z_0-9]+)` \|',s,re.M));check('24 registered models exactly indexed',len(models)==24 and models==index)
api=read('api_crosswalk.csv');check('all API rows unique and complete',len(api)==100 and {r['function'] for r in api}==exports)
check('API categories',sum(r['category']=='scientific' for r in api)==93 and sum(r['category']=='infrastructure' for r in api)==7)
check('all API manuals present',all((root/'man'/r['manual']).exists() for r in api))
check('all API rows in tutorial',all(f"| {r['section']} | `{r['function']}` |" in s for r in api))
check('47 local HTML destinations mapped to source files',set(re.findall(r'\]\((v[^)]+\.html)\)',s))=={p.stem+'.html' for p in (root/'vignettes').glob('*.Rmd') if p.name!=Path(rel).name})
figs=read('figure_crosswalk.csv');check('40 figure IDs planned only',len(figs)==40 and {r['id'] for r in figs}=={f'F{i:02d}' for i in range(1,41)} and all(r['status']=='PLANNED' and f"| {r['id']} |" in s for r in figs))
refs=read('reading_sources.csv');check('five referenced identifiers in document',len(refs)==5 and all(r['identifier'] in s for r in refs))
check('native NOT RUN disclosure','have not been executed' in s and 'Native rendering' in s)
check('64 numerical checks all passed',len(read('reference_checks.csv'))==64 and all(r['status']=='PASS' for r in read('reference_checks.csv')))
manifest=list(csv.DictReader((root/'inst/metadata/vignette_manifest.csv').open()));check('vignette manifest exactly covers sources',len(manifest)==48 and {r['file'] for r in manifest}=={p.name for p in (root/'vignettes').glob('*.Rmd')})
write('length_inventory.csv',[dict(file=Path(rel).name,previous_prose_approx=before,current_prose_approx=after,previous_R_chunks=len(bc),current_R_chunks=len(ac),native='NOT RUN')])
write('chunk_inventory.csv',[dict(label=label,eval_false=bool(re.search(r'eval\s*=\s*FALSE',h)),lines=len(c.splitlines()),runtime='NOT RUN') for label,(h,c) in zip(labels,ac)])
report='\n'.join(('PASS: ' if ok else 'FAIL: ')+label for label,ok in checks)+f'\n{sum(ok for _,ok in checks)}/{len(checks)} static checks. Native R/Julia NOT RUN.\n'
(out/'static_checks.txt').write_text(report);print(report);print('Words',before,'->',after,'chunks',len(bc),'->',len(ac))
if not all(ok for _,ok in checks):sys.exit(1)
