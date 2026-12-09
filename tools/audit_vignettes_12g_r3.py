#!/usr/bin/env python3
"""Static audit against the 12G-R2 source archive; not an R parser or renderer."""
import csv,hashlib,re,sys,tarfile,json
from pathlib import Path
root=Path(__file__).resolve().parents[1]; prior=Path(sys.argv[1]);out=Path(sys.argv[2]) if len(sys.argv)>2 else root/'inst/metadata/editorial_12G_R3';out.mkdir(parents=True,exist_ok=True)
with tarfile.open(prior) as t:
    old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
ids=[20,*range(31,41)]; fs=[next((root/'vignettes').glob(f'v{i:02d}-*.Rmd')) for i in ids];checks=[];rows=[];chunks=[]
def check(label,ok):checks.append((label,bool(ok)))
def write(name,rows):
    with (out/name).open('w',newline='',encoding='utf-8') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def stats(s):
    body=s.split('---',2)[-1];prose=re.sub(r'(?ms)^```.*?^```[^\n]*','',body);prose=re.sub(r'(?m)^\|.*$','',prose)
    words=len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',prose));found=re.findall(r'(?ms)^```\{r([^\n]*)\}\n(.*?)^```\s*$',body);return words,found
exports=set(re.findall(r'(?m)^export\(([^)]+)\)',(root/'NAMESPACE').read_text()))
for p in fs:
    rel=p.relative_to(root).as_posix();s=p.read_text();before,bc=stats(old[rel].decode());after,ac=stats(s);labels=[]
    for i,(head,code) in enumerate(ac,1):
        label=head.strip().split(',')[0].strip();explicit=label and '=' not in label
        if explicit:labels.append(label)
        chunks.append(dict(file=p.name,chunk=i,label=label,eval_false=bool(re.search(r'eval\s*=\s*FALSE',head)),lines=len(code.splitlines()),runtime='NOT RUN'))
    new=s[len(old[rel].decode().rstrip()):]
    check(p.name+' original text retained',s.startswith(old[rel].decode().rstrip()))
    check(p.name+' balanced fences',len(re.findall(r'(?m)^```',s))==2*len(ac))
    check(p.name+' unique explicit labels',len(labels)==len(set(labels)))
    check(p.name+' meets editorial length guide',4000<=after<=4800)
    check(p.name+' expanded with laboratory',after>before and len(ac)>len(bc) and '12gr3' in new)
    check(p.name+' new named nlrFlow calls exist',set(re.findall(r'\b(nl_[a-z_]+)\(\)',new))<=exports)
    rows.append(dict(file=p.name,before_prose_approx=before,after_prose_approx=after,before_R_chunks=len(bc),after_R_chunks=len(ac),length_status='BELOW GUIDE' if after<4000 else 'WITHIN GUIDE' if after<=4800 else 'ABOVE GUIDE',words_to_minimum=max(4000-after,0),native_status='NOT RUN'))
check('11 assigned vignettes',len(fs)==11);check('43 vignettes',len(list((root/'vignettes').glob('*.Rmd')))==43);check('124 Rd files',len(list((root/'man').glob('*.Rd')))==124)
for prefix in ['R/','man/','inst/julia/','inst/extdata/','tests/','inst/metadata/validation_','inst/metadata/editorial_12G/','inst/metadata/editorial_12G_R2/']:
    check(prefix+' all previous files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith(prefix)))
check('other vignette files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith('vignettes/') and k not in {p.relative_to(root).as_posix() for p in fs}))
check('all previous paths retained',all((root/k).is_file() for k in old));check('100 exports and NAMESPACE unchanged',len(exports)==100 and (root/'NAMESPACE').read_bytes()==old['NAMESPACE']);check('block registry unchanged',(root/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'])
check('generic UDE dry run preserved',bool(re.search(r'template="generic",known_rhs=known_rhs,.*dry_run=TRUE',fs[4].read_text())))
check('inverse PINN dry run preserved','estimate_parameters=TRUE, hidden=c(24,24), seed=20260818, dry_run=TRUE' in fs[3].read_text())
check('version consistency',all('0.12.0.9012' in (root/p).read_text() for p in ['DESCRIPTION','CITATION.cff','inst/CITATION']))
for f,n in [('reference_checks.csv',246),('replay_12G_R2_checks.csv',128),('replay_12G_checks.csv',102)]:
    r=list(csv.DictReader((root/'inst/metadata/editorial_12G_R3'/f).open()));check(f+' all passed',len(r)==n and all(x['status']=='PASS' for x in r))
write('length_comparison.csv',rows);write('chunk_inventory.csv',chunks)
summary='\n'.join(('PASS: ' if ok else 'FAIL: ')+name for name,ok in checks)+f'\n{sum(ok for _,ok in checks)}/{len(checks)} static checks. Native R/Julia NOT RUN.\n';(out/'static_checks.txt').write_text(summary);print(summary)
print('Words',sum(r['before_prose_approx'] for r in rows),sum(r['after_prose_approx'] for r in rows));print('Chunks',sum(r['before_R_chunks'] for r in rows),sum(r['after_R_chunks'] for r in rows));print('Within guide',sum(r['length_status']=='WITHIN GUIDE' for r in rows))
if not all(ok for _,ok in checks):sys.exit(1)
