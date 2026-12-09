"""Static planning audit only. Run from package source root with Python 3."""
from pathlib import Path
from collections import Counter
import csv, hashlib, re, sys
root=Path(__file__).resolve().parents[1]
meta=root/'inst/metadata/editorial_12L_1'
def readcsv(p):
    with p.open(encoding='utf8',newline='') as f: return list(csv.DictReader(f))
orig=readcsv(root/'inst/metadata/editorial_12A/infographic_plan.csv')
rows=readcsv(meta/'prompt_manifest.csv'); ledger=readcsv(meta/'asset_review_ledger.csv')
ids=[f'F{i:02d}' for i in range(1,41)]
exports=set(re.findall(r'^export\(([^)]+)\)',(root/'NAMESPACE').read_text(),re.M))
vigs=list((root/'vignettes').glob('*.Rmd'))
checks=[]
def check(name,condition): checks.append((name,'PASS' if condition else 'FAIL'))
check('original IDs unchanged and ordered',[r['id'] for r in orig]==ids)
check('prompt IDs unchanged and ordered',[r['id'] for r in rows]==ids)
check('titles and original vignette IDs preserved',[(r['title_en'],r['vignettes']) for r in rows]==[(r['title_en'],r['vignettes']) for r in orig])
check('40 distinct prompt paths',len({r['prompt_file'] for r in rows})==40)
check('40 distinct native asset stems',len({r['asset_stem'] for r in rows})==40)
check('exactly 40 prompt files',len(list((root/'infographics/prompts').glob('*.md')))==40)
check('all prompt paths exist',all((root/r['prompt_file']).is_file() for r in rows))
check('four batches of ten',Counter(r['batch'] for r in rows)=={f'12L.{i}':10 for i in range(2,6)})
check('four batch files',len(list((root/'infographics/batches').glob('*.md')))==4)
check('100 public exports preserved',len(exports)==100)
check('all mapped interfaces are exported and documented',all(x in exports and (root/f'man/{x}.Rd').is_file() for r in rows for x in r['api'].split(';')))
check('48 vignettes preserved',len(vigs)==48)
check('original vignette targets resolved including bilingual V42',all(set(r['vignette_files'].split(';'))=={p.relative_to(root).as_posix() for tag in r['vignettes'].split(';') for p in vigs if p.name.startswith(tag+'-')} and all(any(p.name.startswith(tag+'-') for p in vigs) for tag in r['vignettes'].split(';')) for r in rows))
check('captions and alt text populated and distinct',all(r['caption'] and r['alt_text'] for r in rows) and len({r['caption'] for r in rows})==40 and len({r['alt_text'] for r in rows})==40)
check('original scientific guardrails retained',all(o['scientific_guardrail'] in r['scientific_guardrail'] for o,r in zip(orig,rows)))
check('all prompts have independent image instruction and pending review',all('Create exactly ONE separate' in (root/r['prompt_file']).read_text(encoding='utf8') and 'IMAGE NOT GENERATED' in (root/r['prompt_file']).read_text(encoding='utf8') for r in rows))
check('all prompts contain expected title, ID, three panels and rejection gate',all(all(s in (root/r['prompt_file']).read_text(encoding='utf8') for s in [r['id'],r['title_en'],'A:','B:','C:','Reject if']) for r in rows))
check('four batches reproduce individual prompts verbatim',all((root/r['prompt_file']).read_text(encoding='utf8') in next((root/'infographics/batches').glob(f"{r['batch'].replace('.','_')}_*.md")).read_text(encoding='utf8') for r in rows))
check('asset ledger IDs ordered',[r['id'] for r in ledger]==ids)
check('asset ledger pending with no invented asset metadata',all(r['status']=='NOT_GENERATED' and r['scientific_review']==r['visual_review']==r['decision']=='PENDING' and not any(r[k] for k in ['actual_filename','actual_format','width_px','height_px','sha256','generator','revision','reviewer','review_date']) for r in ledger))
check('no generated assets in planning directory',all(p.suffix=='.md' for p in (root/'infographics').rglob('*') if p.is_file()))
raw=readcsv(root/'inst/extdata/okra_growth_raw.csv'); means=readcsv(root/'inst/extdata/okra_growth_means.csv')
counts=Counter(r['day_after_flowering'] for r in raw)
check('F06 raw counts verified against packaged dataset',len(raw)==530 and len(counts)==10 and set(counts.values())=={53})
check('F06 mean counts verified against packaged dataset',len(means)==10 and all(int(r['n'])==counts[r['day_after_flowering']] for r in means))
check('canonical prior combined PDF matches original hash',hashlib.sha256((root/'inst/cheatsheets/nlrFlow_cheatsheets_EN.pdf').read_bytes()).hexdigest()=='cbbc80c92eebb815f2cdc41c7a04906476f0d889f5dff9033c5ac660421cb87d')
check('version synchronized',all('0.12.0.9018' in (root/p).read_text() for p in ['DESCRIPTION','CITATION.cff','inst/CITATION']))
check('planning source excluded from R CMD build','^infographics/$' in (root/'.Rbuildignore').read_text())
print('\n'.join(f'{s}: {n}' for n,s in checks))
print(f'{sum(s=="PASS" for _,s in checks)}/{len(checks)} static checks passed')
sys.exit(0 if all(s=='PASS' for _,s in checks) else 1)
