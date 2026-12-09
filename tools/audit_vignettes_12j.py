#!/usr/bin/env python3
"""Bilingual structural audit against the 12I snapshot, not native R acceptance."""
import csv, hashlib, re, sys, tarfile, json
from pathlib import Path
root=Path(__file__).resolve().parents[1]; out=root/'inst/metadata/editorial_12J';out.mkdir(parents=True,exist_ok=True)
with tarfile.open(sys.argv[1]) as t:
    old={m.name.removeprefix('nlrFlow/'):t.extractfile(m).read() for m in t.getmembers() if m.isfile()}
e='vignettes/v42-getting-started-tutorial.Rmd'; p='vignettes/v42-getting-started-tutorial-pt.Rmd'
en=(root/e).read_text(); pt=(root/p).read_text(); checks=[]
def ck(label,val): checks.append((label,bool(val)))
def chunks(s): return re.findall(r'(?ms)^```\{r[^\n]*\}\n.*?^```[^\n]*',s)
def prose(s): return re.sub(r'(?ms)^```.*?^```[^\n]*','',s.split('---',2)[-1])
def maths(s): return re.findall(r'\$\$.*?\$\$|\$[^$\n]+\$',prose(s),flags=re.S)
def words(s):
    s=re.sub(r'(?m)^\|.*$','',prose(s));s=re.split(r'(?m)^## (?:Selected references|Referências selecionadas)$',s)[0];return len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',s))
def rows(s,pattern): return re.findall(pattern,s,re.M)
def read(name): return list(csv.DictReader((root/name).open(encoding='utf-8')))
exports={x.strip('"') for x in rows((root/'NAMESPACE').read_text(),r'^export\(([^)]+)\)')}
ck('12I baseline contains 1121 files',len(old)==1121)
ck('all baseline paths retained',all((root/k).is_file() for k in old))
for prefix in ['R/','man/','inst/julia/','inst/extdata/','tests/','data/','tools/','inst/metadata/validation_','inst/metadata/editorial_12I/']:
    ck(prefix+' previous bytes preserved',all((root/k).is_file() and (root/k).read_bytes()==v for k,v in old.items() if k.startswith(prefix)))
ck('46 other vignettes and bibliography unchanged',all((root/k).read_bytes()==v for k,v in old.items() if k.startswith('vignettes/') and k not in (e,p)))
ck('English edit limited to companion navigation',en==old[e].decode().replace('The Portuguese tutorial is the companion language edition, scheduled for expansion in 12J.','The Portuguese tutorial is the companion language edition, expanded in 12J; see the Portuguese V42 link below.').replace('[Começando com o nlrFlow: um roteiro guiado](v42-getting-started-tutorial-pt.html)','[nlrFlow: dos fundamentos à regressão não linear avançada e à aprendizagem de máquina científica](v42-getting-started-tutorial-pt.html)'))
ck('14 chapters in same order',rows(en,r'^# (\d+)\.')==rows(pt,r'^# (\d+)\.')==list(map(str,range(1,15))))
ck('all 33 R chunks byte-identical',chunks(en)==chunks(pt)==chunks(old[e].decode()) and len(chunks(pt))==33)
ck('11 explicitly disabled chunks',sum(bool(re.search(r'eval\s*=\s*FALSE',c.splitlines()[0])) for c in chunks(pt))==11)
ck('all 123 math expressions identical and in order',maths(en)==maths(pt) and len(maths(pt))==123)
ck('bibliographic citations retained',rows(en,r'^\d+\. .*<https://[^>]+>\.$')==rows(pt,r'^\d+\. .*<https://[^>]+>\.$') and len(rows(pt,r'^\d+\. .*<https://[^>]+>\.$'))==5)
ck('47 valid companion filenames in each edition',all(set(re.findall(r'\]\((v[^)]+\.html)\)',s))=={q.stem+'.html' for q in (root/'vignettes').glob('*.Rmd') if q.name!=Path(rel).name} for s,rel in [(en,e),(pt,p)]))
ck('24 model IDs unchanged and ordered',rows(en,r'^\| `([a-z_0-9]+)` \|')==rows(pt,r'^\| `([a-z_0-9]+)` \|') and len(rows(pt,r'^\| `([a-z_0-9]+)` \|'))==24)
api_pattern=r'^\| (\d+) \| `([^`]+)` \| ([^|]+) \| `([^`]+)` \|'
api=rows(pt,api_pattern); ck('100 API IDs, chapters, original manual titles and files unchanged',api==rows(en,api_pattern) and len(api)==100 and {a[1] for a in api}==exports)
ck('all API manual files exist',all((root/'man'/a[3]).exists() for a in api))
ck('93 scientific and 7 infrastructure labels',len(rows(pt,r'^\| \d+ \| .* \| científica \|$'))==93 and len(rows(pt,r'^\| \d+ \| .* \| infraestrutura \|$'))==7)
fig_pattern=r'^\| (F\d\d) \| [^|]+ \| ([^|]+) \|'
ck('40 planned figure identifiers and linked companion IDs identical',rows(en,fig_pattern)==rows(pt,fig_pattern) and len(rows(pt,fig_pattern))==40)
ck('all 48 vignette manifest entries match files',len(read('inst/metadata/vignette_manifest.csv'))==48 and {r['file'] for r in read('inst/metadata/vignette_manifest.csv')}=={q.name for q in (root/'vignettes').glob('*.Rmd')})
ck('124 manuals',len(list((root/'man').glob('*.Rd')))==124)
ck('100 exports unchanged',len(exports)==100 and (root/'NAMESPACE').read_bytes()==old['NAMESPACE'])
ck('74-block registry unchanged',(root/'inst/metadata/74_BLOCKS_IMPLEMENTATION.csv').read_bytes()==old['inst/metadata/74_BLOCKS_IMPLEMENTATION.csv'])
ck('source version metadata matches',all('0.12.0.9016' in (root/q).read_text() for q in ['DESCRIPTION','CITATION.cff','inst/CITATION']))
ck('native execution not claimed','não foram executados' in pt and 'renderização nativa' in pt)
ck('64 independent references reproduced exactly',(out/'reference_replay.csv').read_bytes()==(root/'inst/metadata/editorial_12I/reference_checks.csv').read_bytes() and len(read('inst/metadata/editorial_12J/reference_replay.csv'))==64 and all(r['status']=='PASS' for r in read('inst/metadata/editorial_12J/reference_replay.csv')))
ck('no unfilled editorial markers',not re.search(r'<!-- .*_MAP -->|TODO|\[INSERT',pt))
# Reports include counts, not claims of semantic or native equivalence.
with (out/'bilingual_inventory.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.writer(f);w.writerow(['edition','prose_lexical_words','numbered_chapters','R_chunks','disabled_R_chunks','math_occurrences','native_status']);
    for lang,s in [('PT previous',old[p].decode()),('EN current',en),('PT current',pt)]:w.writerow([lang,words(s),len(rows(s,r'^# (\d+)\.')),len(chunks(s)),sum('eval=FALSE' in c.splitlines()[0] for c in chunks(s)),len(maths(s)),'NOT RUN'])
with (out/'chunk_crosswalk.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.writer(f);w.writerow(['index','R_chunk_header','sha256','PT_equal_EN','runtime']);
    for i,(a,b) in enumerate(zip(chunks(en),chunks(pt)),1):w.writerow([i,a.splitlines()[0],hashlib.sha256(a.encode()).hexdigest(),a==b,'NOT RUN'])
with (out/'chapter_crosswalk.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.writer(f);w.writerow(['chapter','english','portuguese']);
    for a,b in zip(rows(en,r'^# (\d+\. .+)$'),rows(pt,r'^# (\d+\. .+)$')):w.writerow([a.split('.')[0],a,b])
report='\n'.join(('PASS: ' if b else 'FAIL: ')+a for a,b in checks)+f'\n{sum(b for _,b in checks)}/{len(checks)} static checks; native R/Julia NOT RUN.\n'
(out/'static_checks.txt').write_text(report);print(report)
if not all(b for _,b in checks):sys.exit(1)
