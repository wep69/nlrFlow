"""Static checks on the consolidated source, assets, HTML, and vignette mappings.
Optionally supply the preceding 12L.5 tar.gz to verify preservation byte for byte.
"""
import base64,csv,hashlib,re,sys,tarfile
from pathlib import Path
from html.parser import HTMLParser
from collections import Counter
import fitz
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]; META=ROOT/'inst/metadata/editorial_12L_6'; A=ROOT/'inst/infographics'
read=lambda p:list(csv.DictReader(p.open(encoding='utf-8')))
figs=read(META/'figure_manifest.csv'); maps=read(META/'vignette_figure_mapping.csv'); checks=[]
def ck(n,v): checks.append((n,'PASS' if v else 'FAIL'))
class Atlas(HTMLParser):
 def __init__(self):super().__init__();self.ids=[];self.images=[];self.links=[]
 def handle_starttag(self,t,attrs):
  a=dict(attrs)
  if t=='article':self.ids.append(a.get('id'))
  if t=='img':self.images.append(a)
  if t=='a':self.links.append(a)
a=Atlas();a.feed((A/'nlrFlow_infographics_EN.html').read_text(encoding='utf-8'))
ck('40 unique ordered article IDs',a.ids==[r['id'] for r in figs]==[f'F{i:02d}' for i in range(1,41)])
ck('40 embedded images and SVG links',len(a.images)==40 and len([x for x in a.links if x.get('download')])==40)
ck('no remote navigation',all(x.get('href','').startswith(('#','data:')) for x in a.links))
ck('all index anchors exist',set(x.get('href','')[1:] for x in a.links if x.get('href','').startswith('#'))==set(a.ids+['top']))
for r,img,link in zip(figs,a.images,[x for x in a.links if x.get('download')]):
 id=r['id'];sp=ROOT/r['svg_path'];pp=ROOT/r['png_path'];sha=lambda b:hashlib.sha256(b).hexdigest()
 ck(id+' canonical asset hashes',sha(sp.read_bytes())==r['svg_sha256'] and sha(pp.read_bytes())==r['png_sha256'])
 ck(id+' embedded PNG byte identity and alt',base64.b64decode(img['src'].split(',',1)[1])==pp.read_bytes() and img['alt']==r['alt_text'])
 ck(id+' embedded SVG byte identity',base64.b64decode(link['href'].split(',',1)[1])==sp.read_bytes() and link['download']==sp.name)
 ck(id+' no missing Display font alias','DejaVu Sans Display' not in sp.read_text(encoding='utf-8'))
ck('139 unique figure placements',len(maps)==139 and len({(r['vignette'],r['id']) for r in maps})==139)
ck('39 mapped vignettes',len({r['vignette'] for r in maps})==39)
for r in maps:
 p=ROOT/r['vignette'];s=p.read_text(encoding='utf-8');id=r['id'];chunk=f'infographic-{id.lower()}-12l6'
 ck(r['vignette']+' '+id+' asset/anchor/chunk', (A/'png'/r['asset']).is_file() and s.count('{#'+r['anchor']+'}')==1 and s.count('{r '+chunk+',')==1 and s.count(f'.nlrflow_figure_path_12l6("{r["asset"]}")')==1)
for p in {r['vignette'] for r in maps}:
 s=(ROOT/p).read_text(encoding='utf-8');ck(p+' unique gallery setup',s.count('{r infographic-path-12l6,')==1)
 if 'v42-' in p: ck(p+' 40 index links',len(re.findall(r'^\| \[F\d{2}\]\(#fig-f\d{2}\) \|',s,re.M))==40)
ck('100 public exports',len(re.findall(r'^export\(', (ROOT/'NAMESPACE').read_text(),re.M))==100)
ck('48 Rmd and 124 Rd',len(list((ROOT/'vignettes').glob('*.Rmd')))==48 and len(list((ROOT/'man').glob('*.Rd')))==124)
with fitz.open(A/'nlrFlow_infographics_EN.pdf') as pdf:
 ck('40 vector PDF pages and bookmarks',len(pdf)==40 and len(pdf.get_toc())==40 and all(not p.get_images() for p in pdf))
 ck('PDF page dimensions',all(abs(p.rect.width-841.89)<.1 and abs(p.rect.height-595.28)<.1 for p in pdf))
 for i,p in enumerate(pdf):ck(f'PDF page {i+1} title and caption',figs[i]['title_en'] in p.get_text() and ' '.join(figs[i]['caption'].split()) in ' '.join(p.get_text().split()))
if len(sys.argv)>1:
 with tarfile.open(sys.argv[1]) as tar:
  old={m.name.removeprefix('nlrFlow/'):tar.extractfile(m).read() for m in tar.getmembers() if m.isfile()}
 new={p.relative_to(ROOT).as_posix():p for p in ROOT.rglob('*') if p.is_file()}
 ck('no historical paths removed',set(old)<=set(new)); protected=[p for p in old if p.startswith(('R/','man/','tests/','data/','inst/extdata/','inst/julia/')) or p=='NAMESPACE'];ck(f'{len(protected)} protected files unchanged',all(new[p].read_bytes()==old[p] for p in protected))
 oldfigs=[p for p in old if re.fullmatch(r'inst/infographics/F\d{2}.*\.svg',p)];diff=[p for p in oldfigs if new[p].read_bytes()!=old[p]];ck('only F27 SVG changed',diff==['inst/infographics/F27_model_combination.svg']);ck('F27 change is font-only',new[diff[0]].read_bytes()==old[diff[0]].replace(b'DejaVu Sans Display',b'DejaVu Sans'))
 chunk=re.compile(rb'^```\{r[^\n]*\n.*?^```\s*$',re.M|re.S)
 for p in [p for p in old if p.startswith('vignettes/') and p.endswith('.Rmd')]:
  prev=[x.rstrip() for x in chunk.findall(old[p])];cur=[x.rstrip() for x in chunk.findall(new[p].read_bytes().split(b'<!-- BEGIN 12L.6 FIGURE GALLERY -->')[0])];ck(p+' original R chunks preserved',prev==cur)
with (META/'integration_checks.csv').open('w',encoding='utf-8',newline='') as f:
 w=csv.writer(f);w.writerow(['check','status']);w.writerows(checks)
print(Counter(s for _,s in checks));print('Failures:',[n for n,s in checks if s!='PASS']);assert all(s=='PASS' for _,s in checks)
