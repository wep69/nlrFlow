#!/usr/bin/env python3
"""Static audit against the 12G-R3 snapshot. Not an R parser or renderer."""
from pathlib import Path
import csv,re,sys,tarfile
root=Path(__file__).resolve().parents[1]; out=root/'inst/metadata/editorial_12H'
with tarfile.open(sys.argv[1]) as t:old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
files=sorted(p for p in (root/'vignettes').glob('*.Rmd') if re.match(r'v(14|15|43|44|45|46|47)-',p.name)); checks=[];rows=[];chunks=[]
def check(label,ok):checks.append((label,bool(ok)))
def write(name,rows):
 with (out/name).open('w',newline='',encoding='utf-8') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def stats(s):
 if not s:return 0,[]
 body=s.split('---',2)[-1];prose=re.sub(r'(?ms)^```.*?^```[^\n]*','',body);prose=re.sub(r'(?m)^\|.*$','',prose)
 return len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',prose)),re.findall(r'(?ms)^```\{r([^\n]*)\}\n(.*?)^```\s*$',body)
exports=set(re.findall(r'(?m)^export\(([^)]+)\)',(root/'NAMESPACE').read_text()))
for p in files:
 rel=p.relative_to(root).as_posix();s=p.read_text();before,bc=stats(old.get(rel,b'').decode());after,ac=stats(s);labels=[]
 for i,(head,code) in enumerate(ac,1):
  label=head.strip().split(',')[0].strip()
  if label and '=' not in label:labels.append(label)
  chunks.append(dict(file=p.name,chunk=i,label=label,eval_false=bool(re.search(r'eval\s*=\s*FALSE',head)),lines=len(code.splitlines()),runtime='NOT RUN'))
 calls=set(re.findall(r'\b(nl_[a-z_]+)\s*\(', '\n'.join(c for h,c in ac)))
 check(p.name+' balanced fences',len(re.findall(r'(?m)^```',s))==2*len(ac))
 check(p.name+' unique explicit labels',len(labels)==len(set(labels)))
 check(p.name+' package load and vignette index','library(nlrFlow)' in s and '\\VignetteIndexEntry{' in s)
 check(p.name+' called nl_* functions exported',calls<=exports)
 check(p.name+' meaningful expansion',after>before and len(ac)>=len(bc))
 if rel in old:check(p.name+' previous text retained',s.startswith(old[rel].decode().rstrip()))
 else:
  check(p.name+' three solved problems',len(re.findall(r'\*\*Problem \d',s))>=3)
  check(p.name+' no claim of native execution',bool(re.search(r'Native .*pending|native .*pending|not yet been executed',s)))
  check(p.name+' figure plan','Planned figure' in s)
 rows.append(dict(file=p.name,status='REVISED' if rel in old else 'NEW',before_prose_approx=before,after_prose_approx=after,before_R_chunks=len(bc),after_R_chunks=len(ac),length_status='BELOW GUIDE' if after<4000 else 'WITHIN GUIDE' if after<=4800 else 'ABOVE GUIDE',words_to_minimum=max(4000-after,0),native_status='NOT RUN'))
check('7 assigned vignettes',len(files)==7);check('5 new vignettes',sum(r['status']=='NEW' for r in rows)==5);check('48 vignettes',len(list((root/'vignettes').glob('*.Rmd')))==48)
check('124 Rd',len(list((root/'man').glob('*.Rd')))==124)
for prefix in ['R/','man/','inst/julia/','inst/extdata/','tests/','inst/metadata/validation_','inst/metadata/editorial_12G_R3/']:
 check(prefix+' previous files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith(prefix)))
check('other prior vignette files unchanged',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith('vignettes/') and k not in {p.relative_to(root).as_posix() for p in files}))
check('all previous paths retained',all((root/k).is_file() for k in old))
check('100 exports and NAMESPACE unchanged',len(exports)==100 and (root/'NAMESPACE').read_bytes()==old['NAMESPACE'])
check('block registry unchanged',(root/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'])
check('version consistent',all('0.12.0.9013' in (root/p).read_text() for p in ['DESCRIPTION','CITATION.cff','inst/CITATION']))
manifest=list(csv.DictReader((root/'inst/metadata/vignette_manifest.csv').open()));check('vignette manifest exact file coverage',len(manifest)==48 and {r['file'] for r in manifest}=={p.name for p in (root/'vignettes').glob('*.Rmd')})
for f,n in [('reference_checks.csv',64),('replay_11A_checks.csv',48),('replay_11B_checks.csv',107),('replay_11C_checks.csv',78),('replay_11D_checks.csv',64),('replay_11E_checks.csv',60)]:
 r=list(csv.DictReader((out/f).open()));check(f+' all passed',len(r)==n and all(x['status']=='PASS' for x in r))
write('length_inventory.csv',rows);write('chunk_inventory.csv',chunks)
summary='\n'.join(('PASS: ' if ok else 'FAIL: ')+name for name,ok in checks)+f'\n{sum(ok for _,ok in checks)}/{len(checks)} static checks. Native R/Julia NOT RUN.\n';(out/'static_checks.txt').write_text(summary);print(summary)
print('Words:',sum(r['after_prose_approx'] for r in rows),'new only:',sum(r['after_prose_approx'] for r in rows if r['status']=='NEW'));print('Chunks:',sum(r['after_R_chunks'] for r in rows),'disabled:',sum(r['eval_false'] for r in chunks))
if not all(ok for _,ok in checks):sys.exit(1)
