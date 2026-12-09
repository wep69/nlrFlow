#!/usr/bin/env python3
"""Lexical editorial inventory; not an R parser or an example execution test."""
import csv, hashlib, re, sys
from pathlib import Path
from collections import Counter
from infrastructure_exports import all_exports, scientific_exports
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]) if len(sys.argv)>1 else root/'inst/metadata/editorial_12A'
out.mkdir(parents=True,exist_ok=True)
read=lambda p:p.read_text(encoding='utf-8')
def rows(p):
    with p.open(encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
def save(name,records):
    with (out/name).open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(records[0]));w.writeheader();w.writerows(records)
exports=all_exports(root); scientific=set(scientific_exports(root))
vs=sorted((root/'vignettes').glob('*.Rmd')); texts={p.name:read(p) for p in vs}
manifest={r['file']:r for r in rows(root/'inst/metadata/vignette_manifest.csv')}
manuals={p.name:read(p) for p in sorted((root/'man').glob('*.Rd'))}
# A call is a lexical occurrence, possibly in comments or disabled chunks.
def calls(s,fn):return len(re.findall(r'(?<![\w.])'+re.escape(fn)+r'\s*\(',s))
def phase(n):
    if n==42:return '12I/12J'
    if n in (1,2,3,4,5,6,7):return '12D'
    if n in (8,9,10,11,12,21,24,25,26):return '12E'
    if n in (13,16,22,23,28,29):return '12F'
    if n==20 or 31<=n<=40:return '12G'
    if n in (14,15):return '12H'
    return '12C'
vr=[]
for p in vs:
    s=texts[p.name]; n=int(p.name[1:3]); ph=phase(n) if n!=42 else ('12J' if p.stem.endswith('-pt') else '12I')
    front=s.split('---',2)[1] if s.startswith('---') else ''
    title=re.search(r'^title:\s*(.+)$',front,re.M)
    prose=re.sub(r'(?ms)^```.*?^```[^\n]*','',s.split('---',2)[-1]); words=len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',prose))
    cs=[f for f in exports if calls(s,f)]
    vr.append(dict(file=p.name,language='pt-BR' if ph=='12J' else 'en',title=title.group(1).strip('"') if title else '',manifest_title=manifest.get(p.name,{}).get('title',''),phase=ph,prose_words=words,source_words=len(s.split()),r_chunks=len(re.findall(r'^```\{r(?:[ ,}]|$)',s,re.M)),eval_false_mentions=len(re.findall(r'eval\s*=\s*FALSE',s)),functions_called=';'.join(cs),bibliography_declared='yes' if 'bibliography:' in front else 'no',priority='P0' if words<100 or ph in ('12I','12J') else 'P1',native_status='NOT RUN'))
save('vignette_inventory.csv',vr)
fr=[]
for fn in exports:
    file='pipe.Rd' if fn=='%>%' else fn+'.Rd'; s=manuals.get(file,''); ex=re.search(r'\\examples\{(.*)\}\s*$',s,re.S); body=ex.group(1) if ex else ''
    found=[v for v,t in texts.items() if calls(t,fn)]
    title=re.search(r'\\title\{([^\n]+)\}',s)
    fr.append(dict(function=fn,category='scientific' if fn in scientific else 'infrastructure',manual=file,manual_present='yes' if s else 'no',manual_title=title.group(1) if title else '',example_calls=calls(body,fn),dontrun_markers=body.count('\\dontrun'),donttest_markers=body.count('\\donttest'),vignette_calls=len(found),vignettes=';'.join(found),example_semantic_status='REVIEW REQUIRED' if fn in scientific else 'INFRASTRUCTURE REVIEW',runtime='NOT RUN'))
save('function_inventory.csv',fr)
# Citation key synchronization (not external DOI verification).
keys=lambda s:set(re.findall(r'^@\w+\s*\{\s*([^,\s]+)\s*,',s,re.M))
b=keys(read(root/'references/references.bib')); vb=keys(read(root/'vignettes/references.bib')); ris=set(re.findall(r'^ID\s+-\s+(.+)$',read(root/'references/references.ris'),re.M)); meta={r['key'] for r in rows(root/'inst/metadata/reference_metadata.csv')}
# Pandoc citation keys outside fenced code; excludes roxygen comments and email addresses.
cited={}
for v,t in texts.items():
    t=re.sub(r'(?ms)^```.*?^```[^\n]*','',t)
    for k in re.findall(r'(?<![\w/])@([A-Za-z][\w:-]*)',t):cited.setdefault(k,[]).append(v)
save('reference_inventory.csv',[dict(key=k,package_bib=k in b,vignette_bib=k in vb,ris=k in ris,metadata=k in meta,cited_in=';'.join(sorted(set(cited.get(k,[])))),status='MISSING KEY' if k in cited and k not in vb else 'KEY AUDIT ONLY') for k in sorted(b|vb|ris|meta|set(cited))])
# Existing dataset provenance/row count/hash checks.
dr=[]
for r in rows(root/'inst/metadata/dataset_manifest.csv'):
    p=root/'inst/extdata'/r['file']; count=len(rows(p)); h=hashlib.sha256(p.read_bytes()).hexdigest()
    dr.append(dict(file=r['file'],rows=count,manifest_rows=r['rows'],sha256=h,manifest_match=str(count)==r['rows'] and h==r['sha256']))
save('dataset_inventory.csv',dr)
summary={ 'vignettes':len(vr),'Rd_files':len(manuals),'exports':len(fr),'scientific':len(scientific),'manuals_present':sum(r['manual_present']=='yes' for r in fr),'scientific_examples_ge_3':sum(r['category']=='scientific' and r['example_calls']>=3 for r in fr),'functions_with_vignette_call':sum(r['vignette_calls']>0 for r in fr),'scientific_with_vignette_call':sum(r['category']=='scientific' and r['vignette_calls']>0 for r in fr),'eval_false_mentions':sum(r['eval_false_mentions'] for r in vr),'vignettes_under_100_prose_words':sum(r['prose_words']<100 for r in vr),'bibliography_declared':sum(r['bibliography_declared']=='yes' for r in vr),'bib_keys':len(b),'cited_keys':len(cited),'missing_citation_keys':len(set(cited)-vb),'datasets_matching':sum(r['manifest_match'] for r in dr),'datasets':len(dr),'manifest_matches_vignettes':set(manifest)==set(texts),'bibliography_key_sets_match':b==vb==ris==meta}
(out/'inventory_summary.txt').write_text('\n'.join(f'{k}: {v}' for k,v in summary.items())+'\n',encoding='utf-8')
print((out/'inventory_summary.txt').read_text())
