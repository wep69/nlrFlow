"""Consolidate the 40 SVG illustrations without executing nlrFlow.
Run from package root: python tools/consolidate_infographics_12l6.py
Dependencies: CairoSVG, PyMuPDF, Pillow, fonts DejaVu Sans and STIXSizeOneSym.
Historical batch generators are unchanged. Apply this script after regenerating them.
"""
import base64,csv,hashlib,html,io,json,re,xml.etree.ElementTree as ET
from pathlib import Path
import cairosvg,fitz
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
ASSET=ROOT/'inst/infographics'; PNG=ASSET/'png'; PNG.mkdir(exist_ok=True)
META=ROOT/'inst/metadata/editorial_12L_6'; META.mkdir(exist_ok=True)
rows=list(csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open(encoding='utf-8')))
assert len(rows)==40 and [r['id'] for r in rows]==[f'F{i:02d}' for i in range(1,41)]
# A renderer showed a missing sum glyph with the original mathtext font alias.
p=ASSET/'F27_model_combination.svg'; b=p.read_bytes(); p.write_bytes(b.replace(b'DejaVu Sans Display',b'DejaVu Sans'))
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
ns={'s':'http://www.w3.org/2000/svg'}
records=[]; doc=fitz.open(); toc=[]; cards=[]; checks=[]
def ck(name,ok):
    checks.append((name,'PASS' if ok else 'FAIL'))
    if not ok: raise ValueError(name)
for row in rows:
    id=row['id']; p=ASSET/(row['asset_stem']+'.svg'); png=PNG/(p.stem+'.png'); root=ET.parse(p).getroot()
    ck(id+' title and alt',root.find('s:title',ns).text==row['title_en'] and root.find('s:desc',ns).text==row['alt_text'])
    v=list(map(float,root.attrib['viewBox'].split())); ck(id+' native SVG 3:2',v[2]/v[3]==1.5 and root.find('.//s:path',ns) is not None and root.find('.//s:image',ns) is None)
    ck(id+' safe local SVG',root.find('.//s:script',ns) is None and not any(v.startswith(('http:','https:','file:')) for e in root.iter() for k,v in e.attrib.items() if k.endswith('href')))
    cairosvg.svg2png(url=str(p),write_to=str(png),output_width=1500,output_height=1000)
    with Image.open(png) as im: ck(id+' PNG dimensions',im.size==(1500,1000))
    # Vector SVG -> PDF; embed as Form XObject without rasterizing.
    src=fitz.open(stream=cairosvg.svg2pdf(url=str(p)),filetype='pdf')
    page=doc.new_page(width=841.89,height=595.28)
    page.show_pdf_page(fitz.Rect(16,8,825.89,548),src,0,keep_proportion=True)
    src.close()
    rest=page.insert_textbox(fitz.Rect(32,549,810,581),row['caption'],fontsize=10,fontname='helv',color=(.09,.20,.30),align=0)
    ck(id+' PDF caption fits',rest>=0)
    page.insert_text((32,589),f'nlrFlow | 0.12.0.9023 | {id}',fontsize=8,fontname='helv',color=(.42,.45,.49))
    page.insert_text((773,589),f'{len(toc)+1}/40',fontsize=8,fontname='helv',color=(.42,.45,.49))
    toc.append([1,id+' | '+row['title_en'],len(toc)+1]);
    e=html.escape; data=base64.b64encode(png.read_bytes()).decode(); svg=base64.b64encode(p.read_bytes()).decode()
    cards.append(f'<article id="{id}"><h2>{id} · {e(row["title_en"])}</h2><figure><img loading="lazy" width="1500" height="1000" alt="{e(row["alt_text"],quote=True)}" src="data:image/png;base64,{data}"><figcaption>{e(row["caption"])}</figcaption></figure><p class="meta">Companion vignettes: {e(row["vignettes"])}. API: {e(row["api"].replace(";",", "))}.</p><p class="meta">Scientific guardrail: {e(row["scientific_guardrail"])}</p><a href="data:image/svg+xml;base64,{svg}" download="{p.name}">Native SVG</a> · <a href="#top">Back to index</a></article>')
    records.append(dict(id=id,title_en=row['title_en'],svg_path=p.relative_to(ROOT).as_posix(),png_path=png.relative_to(ROOT).as_posix(),svg_sha256=sha(p),png_sha256=sha(png),caption=row['caption'],alt_text=row['alt_text'],vignette_files=row['vignette_files'],api=row['api'],scientific_guardrail=row['scientific_guardrail'],pdf_page=len(toc),visual_review='REVIEWED_PRELIMINARY',independent_scientific_review='PENDING'))
    print(id,flush=True)
doc.set_toc(toc);doc.set_metadata({'title':'nlrFlow | Scientific infographic atlas F01-F40','author':'nlrFlow documentation','subject':'Conceptual teaching illustrations; not empirical results','keywords':'nlrFlow, nonlinear regression, SciML'})
# Clean metadata timestamps kept out of the generated document.
pdf=ASSET/'nlrFlow_infographics_EN.pdf';doc.save(pdf,garbage=4,deflate=True);doc.close()
with fitz.open(pdf) as doc:
    ck('PDF exactly 40 pages and bookmarks',len(doc)==40 and len(doc.get_toc())==40)
    for i,page in enumerate(doc):
        ck(f'F{i+1:02d} PDF vector and searchable title',not page.get_images() and rows[i]['title_en'] in page.get_text() and f'F{i+1:02d}' in page.get_text())
nav=''.join(f'<li><a href="#{r["id"]}">{r["id"]} · {html.escape(r["title_en"])}</a></li>' for r in rows)
header='''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>nlrFlow scientific infographic atlas</title><style>html{scroll-behavior:smooth}body{margin:0;background:#f3f7f8;color:#17324d;font:16px/1.55 system-ui,sans-serif}header,main{max-width:1100px;margin:auto;padding:24px}header{border-bottom:3px solid #007c83}h1{font-size:clamp(1.8rem,4vw,3rem);line-height:1.12}h2{font-size:1.5rem}a{color:#00676e}a:focus{outline:3px solid #d97706}nav ul{columns:2;padding-left:1.25em}nav li{break-inside:avoid;margin:4px 0}article{background:white;margin:20px 0;padding:24px;border:1px solid #d7e2e5;border-radius:12px;scroll-margin-top:16px}figure{margin:0}img{width:100%;height:auto;display:block}figcaption{border-left:4px solid #007c83;padding-left:12px;margin-top:12px}.meta{font-size:.9rem;color:#374151}small{color:#374151}@media(max-width:600px){nav ul{columns:1}article{padding:12px}}@media print{nav{display:none}article{break-after:page;border:none}body{background:white}}</style></head><body><header id="top"><small>nlrFlow / Development snapshot 0.12.0.9023</small><h1>Scientific infographic atlas</h1><p>40 teaching illustrations, F01–F40. All plots are conceptual or computed examples except the recorded okra counts (F06). Not empirical evidence or native package validation.</p><p>PNG previews avoid browser font dependencies; each original editable SVG is embedded as a separate asset. No internet connection is required.</p><nav aria-label="Figure index"><ul>'''
(ASSET/'nlrFlow_infographics_EN.html').write_text(header+nav+'</ul></nav></header><main>'+''.join(cards)+'</main></body></html>',encoding='utf-8')
with (META/'figure_manifest.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.DictWriter(f,fieldnames=list(records[0]));w.writeheader();w.writerows(records)
with (META/'render_checks.csv').open('w',newline='',encoding='utf-8') as f:
    w=csv.writer(f);w.writerow(['check','status']);w.writerows(checks)
print(f'{len(checks)} checks passed; PDF and HTML written')
