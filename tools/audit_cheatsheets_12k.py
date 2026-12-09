"""Non-native PDF/source audit and independent teaching arithmetic."""
from pathlib import Path
import re,csv,math,fitz
from fontTools.ttLib import TTFont
import os
root=Path(__file__).resolve().parents[1]; base=root/'cheatsheet'; meta=root/'inst/metadata/editorial_12K';meta.mkdir(exist_ok=True)
checks=[]
def check(name,condition):
    assert condition,name
    checks.append((name,'PASS'))
text=(base/'content.md').read_text(); doc=fitz.open(base/'nlrFlow_cheatsheets_EN.pdf'); alltext='\n'.join(p.get_text() for p in doc)
check('20 pages',len(doc)==20);check('10 outline destinations',len(doc.get_toc())==10)
check('10 individual PDFs',len(list((base/'pdf').glob('CS*.pdf')))==10)
for i in range(10):
    with fitz.open(base/'pdf'/f'CS{i+1:02d}.pdf') as item:
        check(f'CS{i+1:02d} two pages and exact extracted text',len(item)==2 and all(item[j].get_text()==doc[2*i+j].get_text() for j in range(2)))
for i,p in enumerate(doc,1):
    check(f'page {i:02d} A4 landscape and text in bounds',abs(p.rect.width-841.89)<.02 and abs(p.rect.height-595.28)<.02 and all(b[0]>=0 and b[1]>=0 and b[2]<=p.rect.width+.1 and b[3]<=p.rect.height+.1 for b in p.get_text('blocks')))
    check(f'page {i:02d} status and readable text',len(p.get_text())>900 and 'R/Julia examples not run' in p.get_text() and '\ufffd' not in p.get_text())
rows=list(csv.DictReader((base/'layout_audit.csv').open()));check('all card bottoms clear',len(rows)==20 and min(float(r['minimum_card_bottom_clearance_pt']) for r in rows)>=7)
fontdir=Path(os.environ.get('NLRFLOW_FONT_DIR','/usr/share/fonts/truetype/dejavu'))
cmap=TTFont(fontdir/'DejaVuSans.ttf').getBestCmap();check('non-ASCII source glyphs in font',all(ord(c) in cmap for c in text if ord(c)>127))
idx=list(csv.DictReader((base/'api_index.csv').open()));export={n.strip('"') for n in re.findall(r'^export\((.*?)\)',(root/'NAMESPACE').read_text(),re.M)}
check('100 unique exports indexed',len(idx)==len(export)==100 and {r['interface'] for r in idx}==export)
check('all 100 names visible in PDF',all(r['interface'] in alltext for r in idx));check('all reference manuals present',all((root/'man'/r['manual']).is_file() for r in idx))
check('80 cards, 30 equations, 21 R snippets',len(re.findall(r'^### ',text,re.M))==80 and len(re.findall(r'^FORMULA:',text,re.M))==30 and len(re.findall(r'^CODE:',text,re.M))==len(re.findall(r'^ENDCODE$',text,re.M))==21)
# Registry landmarks taken from the exact V42 model table.
v=(root/'vignettes/v42-getting-started-tutorial.Rmd').read_text(); registry=v.split('| Registered model | Landmark or interpretation | Caution |')[1].split('\n\n')[0]
models=[]
for ln in registry.splitlines():
    if ln.startswith('| `'):
        model,meaning,caution=[x.strip().replace('`','') for x in ln.strip('|').split('|')];models.append((model,meaning,caution))
check('24 exact registry names indexed',len(models)==24 and len({r[0] for r in models})==24)
with (base/'model_index.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['model','landmark','caution']);w.writerows(models)
refs=[]
def ref(label,value,expected,tol=1e-8):
    passed=abs(value-expected)<=tol;assert passed,label;refs.append((label,value,expected,tol,'PASS'))
ref('CS02 logistic half response',20/(1+math.exp(0)),10)
ref('CS02 logistic peak derivative',20/12,1.67,.005)
ref('CS02 light compensation',2*20/(.05*(20-2)),44.44,.005)
ref('CS02 light compensation root',20*.05*(40/.9)/(20+.05*(40/.9))-2,0)
ref('CS05 normal posterior mean',8/4.25,1.8824,.00005)
ref('CS05 normal posterior SD',math.sqrt(1/4.25),.4851,.00005)
for x,y,m in [(0,4,800),(50,6,1050),(100,6.5,1000)]:ref(f'CS06 margin at {x}',200*y-3*x,m)
ref('CS07 exponential remaining pool',100*math.exp(-.03*60),16.53,.005)
ref('CS08 first curve derivative at zero',12/4,3)
ref('CS08 second curve derivative at zero',24/8,3)
ref('CS08 feasible policy count',sum(5+a+b-4>=3 and a+b<=4 for a in [0,2] for b in [0,2]),3)
with (meta/'reference_checks.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['reference','computed','stated','tolerance','status']);w.writerows(refs)
with (meta/'static_checks.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['check','status']);w.writerows(checks)
print(f'{len(checks)} static/PDF checks; {len(refs)} arithmetic references; all PASS. Native R/Julia NOT RUN.')
