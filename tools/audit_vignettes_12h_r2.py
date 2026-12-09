#!/usr/bin/env python3
"""Editorial/byte-level audit against the 12H snapshot. Not an R parser."""
from pathlib import Path
import csv,re,sys,tarfile,hashlib,json
root=Path(__file__).resolve().parents[1]; out=root/'inst/metadata/editorial_12H_R2'
with tarfile.open(sys.argv[1]) as t: old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
files=sorted(p for p in (root/'vignettes').glob('*.Rmd') if re.match(r'v(14|15|43|44|45|46|47)-',p.name)); selected={p.relative_to(root).as_posix() for p in files}
checks=[]; rows=[]; chunks=[]
def check(label,ok): checks.append((label,bool(ok)))
def write(name,data):
    with (out/name).open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(data[0]));w.writeheader();w.writerows(data)
def stats(s):
    body=s.split('---',2)[-1];prose=re.sub(r'(?ms)^```.*?^```[^\n]*','',body);prose=re.sub(r'(?m)^\|.*$','',prose)
    return len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',prose)),re.findall(r'(?ms)^```\{r([^\n]*)\}\n(.*?)^```\s*$',body)
exports=set(re.findall(r'(?m)^export\(([^)]+)\)',(root/'NAMESPACE').read_text()))
for p in files:
    rel=p.relative_to(root).as_posix();s=p.read_text();before,bc=stats(old[rel].decode());after,ac=stats(s);labels=[]
    for i,(head,code) in enumerate(ac,1):
        label=head.strip().split(',')[0].strip()
        if label and '=' not in label:labels.append(label)
        chunks.append(dict(file=p.name,chunk=i,label=label,eval_false=bool(re.search(r'eval\s*=\s*FALSE',head)),lines=len(code.splitlines()),runtime='NOT RUN'))
    calls=set(re.findall(r'\b(nl_[a-z_]+)\s*\(', '\n'.join(c for h,c in ac)))
    check(p.name+' balanced fences',len(re.findall(r'(?m)^```',s))==2*len(ac))
    check(p.name+' unique explicit chunk labels',len(labels)==len(set(labels)))
    check(p.name+' package load and vignette index','library(nlrFlow)' in s and '\\VignetteIndexEntry{' in s)
    check(p.name+' called nl_* names exported',calls<=exports)
    check(p.name+' prior text retained',s.startswith(old[rel].decode().rstrip()))
    check(p.name+' editorial guide met',4000<=after<=4800)
    check(p.name+' new chunks and solved problems',len(ac)>len(bc) and len(re.findall(r'\*\*Problem \d',s))>=5)
    check(p.name+' pending native status',bool(re.search(r'[Nn]ative [^\n]*(pending|remain)',s)))
    rows.append(dict(file=p.name,before_prose_approx=before,after_prose_approx=after,before_R_chunks=len(bc),after_R_chunks=len(ac),new_R_chunks=len(ac)-len(bc),length_status='WITHIN GUIDE' if 4000<=after<=4800 else 'OUTSIDE GUIDE',native_status='NOT RUN'))
check('seven assigned vignettes',len(files)==7)
check('48 vignettes',len(list((root/'vignettes').glob('*.Rmd')))==48)
check('124 Rd',len(list((root/'man').glob('*.Rd')))==124)
for prefix in ['R/','man/','inst/julia/','inst/extdata/','tests/','inst/metadata/validation_','inst/metadata/editorial_12H/','data/']:
    check(prefix+' previous files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith(prefix)))
check('all other vignette files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith('vignettes/') and k not in selected))
check('all previous paths retained',all((root/k).is_file() for k in old))
check('100 exports and unchanged NAMESPACE',len(exports)==100 and (root/'NAMESPACE').read_bytes()==old['NAMESPACE'])
check('block registry unchanged',(root/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'])
check('version consistent',all('0.12.0.9014' in (root/p).read_text() for p in ['DESCRIPTION','CITATION.cff','inst/CITATION']))
manifest=list(csv.DictReader((root/'inst/metadata/vignette_manifest.csv').open()));check('vignette manifest exact file coverage',len(manifest)==48 and {r['file'] for r in manifest}=={p.name for p in (root/'vignettes').glob('*.Rmd')})
models=set(re.findall(r'^    ([a-z_0-9]+) = list\(category=',(root/'R/model-registry.R').read_text(),re.M)); index=set(re.findall(r'^\| `([a-z_0-9]+)` \|', (root/'vignettes/v43-parameter-interpretation.Rmd').read_text(),re.M));check('24-model index exact coverage',len(models)==24 and models==index)
for name,n in [('reference_checks.csv',176),('replay_12H_checks.csv',64)]:
    rr=list(csv.DictReader((out/name).open()));check(name+' all passed',len(rr)==n and all(x['status']=='PASS' for x in rr))
write('length_inventory.csv',rows);write('chunk_inventory.csv',chunks)
summary='\n'.join(('PASS: ' if ok else 'FAIL: ')+label for label,ok in checks)+f'\n{sum(ok for _,ok in checks)}/{len(checks)} static checks. Native R/Julia NOT RUN.\n';(out/'static_checks.txt').write_text(summary);print(summary)
print('Words:',sum(r['before_prose_approx'] for r in rows),'->',sum(r['after_prose_approx'] for r in rows));print('Chunks:',sum(r['before_R_chunks'] for r in rows),'->',sum(r['after_R_chunks'] for r in rows),'disabled:',sum(r['eval_false'] for r in chunks))
if not all(ok for _,ok in checks):sys.exit(1)
