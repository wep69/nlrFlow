#!/usr/bin/env python3
"""Static editorial audit against the prior source archive; does not parse or execute R."""
import csv,hashlib,re,sys,tarfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]; prior=Path(sys.argv[1]); out=Path(sys.argv[2]) if len(sys.argv)>2 else root/'inst/metadata/editorial_12G';out.mkdir(parents=True,exist_ok=True)
with tarfile.open(prior) as t:
    old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
ids=[20,*range(31,41)]; fs=[next((root/'vignettes').glob(f'v{i:02d}-*.Rmd')) for i in ids]; checks=[]; rows=[]; chunks=[]
def check(label,ok):checks.append((label,bool(ok)))
def write(name,rows):
    with (out/name).open('w',newline='',encoding='utf-8') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def stats(s):
    body=s.split('---',2)[-1]; prose=re.sub(r'(?ms)^```.*?^```[^\n]*','',body);prose=re.sub(r'(?m)^\|.*$','',prose)
    words=len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',prose)); found=re.findall(r'(?ms)^```\{r([^\n]*)\}\n(.*?)^```\s*$',body);return words,found
for p in fs:
    rel=p.relative_to(root).as_posix();s=p.read_text();before,bc=stats(old[rel].decode());after,ac=stats(s); labels=[]
    for i,(head,code) in enumerate(ac,1):
        label=head.strip().split(',')[0].strip();explicit=label and '=' not in label
        if explicit:labels.append(label)
        chunks.append(dict(file=p.name,chunk=i,label=label,eval_false=bool(re.search(r'eval\s*=\s*FALSE',head)),lines=len(code.splitlines()),runtime='NOT RUN'))
    check(p.name+' balanced R fences',len(re.findall(r'(?m)^```',s))==2*len(ac));check(p.name+' unique labels',len(labels)==len(set(labels)));check(p.name+' package load and new laboratory', 'library(nlrFlow)' in s and 'lab-' in s);check(p.name+' expanded',after>before and len(ac)>len(bc));
    rows.append(dict(file=p.name,before_prose_approx=before,after_prose_approx=after,before_R_chunks=len(bc),after_R_chunks=len(ac),length_status='BELOW GUIDE' if after<4000 else 'WITHIN GUIDE' if after<=4800 else 'ABOVE GUIDE',native_status='NOT RUN'))
check('eleven assigned vignettes',len(fs)==11);check('43 vignettes',len(list((root/'vignettes').glob('*.Rmd')))==43);check('124 Rd files',len(list((root/'man').glob('*.Rd')))==124)
for prefix in ['R/','man/','inst/julia/','inst/extdata/','tests/']:
    check(prefix+' all previous files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith(prefix)))
check('other vignette files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith('vignettes/') and k not in {p.relative_to(root).as_posix() for p in fs}))
check('all previous source paths preserved',all((root/k).is_file() for k in old));check('NAMESPACE unchanged',(root/'NAMESPACE').read_bytes()==old['NAMESPACE']);check('block registry unchanged',(root/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'])
check('generic UDE spec only',bool(re.search(r'template="generic",known_rhs=known_rhs,.*dry_run=TRUE',fs[4].read_text())))
check('inverse PINN spec only','estimate_parameters=TRUE, hidden=c(24,24), seed=20260818, dry_run=TRUE' in fs[3].read_text())
check('population example repair','crop_ode_model' not in fs[0].read_text() and fs[0].read_text().count('nl_dynamic(model,d,est=')==3)
check('v40 common cutoff and training refit',fs[-1].read_text().count('validation_after=cutoff')==2 and 'subset(d,day<=cutoff)' in fs[-1].read_text())
check('version consistency',all('0.12.0.9010' in (root/p).read_text() for p in ['DESCRIPTION','CITATION.cff','inst/CITATION']))
check('102 independent checks',len(list(csv.DictReader((root/'inst/metadata/editorial_12G/reference_checks.csv').open())))==102 and all(r['status']=='PASS' for r in csv.DictReader((root/'inst/metadata/editorial_12G/reference_checks.csv').open())))
check('263 earlier reference replay','263/263 independent reference checks' in (root/'inst/metadata/editorial_12G/replay_10A_10F.log').read_text())
write('length_comparison.csv',rows);write('chunk_inventory.csv',chunks)
summary='\n'.join(('PASS: ' if ok else 'FAIL: ')+name for name,ok in checks)+f'\n{sum(ok for _,ok in checks)}/{len(checks)} static checks. Native R/Julia NOT RUN.\n';(out/'static_checks.txt').write_text(summary);print(summary)
print('Words',sum(r['before_prose_approx'] for r in rows),sum(r['after_prose_approx'] for r in rows));print('Chunks',sum(r['before_R_chunks'] for r in rows),sum(r['after_R_chunks'] for r in rows))
if not all(ok for _,ok in checks):sys.exit(1)
