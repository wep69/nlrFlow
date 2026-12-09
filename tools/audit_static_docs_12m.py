#!/usr/bin/env python3
"""Audit offline library: source identity, local links, embedded figures and PDF readability."""
from pathlib import Path
from urllib.parse import urlsplit,unquote
import argparse,csv,hashlib,base64,collections,re,sys
import fitz
from bs4 import BeautifulSoup
from PIL import Image,ImageOps,ImageDraw

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main(root,out,preview):
 root=root.resolve();out=out.resolve();preview.mkdir(parents=True,exist_ok=True);audit=out/'audit';audit.mkdir(exist_ok=True)
 rows=list(csv.DictReader((out/'render_inventory.csv').open(encoding='utf-8')));reports=[];broken=[];checks=[];figures=0;pages=0;thumbs=[]
 def ck(name,ok,detail=''):checks.append([name,'PASS' if ok else 'FAIL',detail])
 ck('48 render rows',len(rows)==48);ck('124 original Rd files',len(list((out/'source/man').glob('*.Rd')))==124)
 for p in (root/'man').glob('*.Rd'):ck('Rd identity '+p.name,sha(p)==sha(out/'source/man'/p.name))
 assets={sha(p) for p in (root/'inst/infographics/png').glob('*.png')}
 for r in rows:
  p=root/'vignettes'/r['file'];stem=p.stem;h=out/'vignettes'/f'{stem}.html';pdf=out/'vignettes'/f'{stem}.pdf'
  ck('Rmd identity '+p.name,sha(p)==sha(out/'source/vignettes'/p.name));s=BeautifulSoup(h.read_text(encoding='utf-8'),'html.parser');imgs=s.find_all('img');figures+=len(imgs)
  good=all(i.get('src','').startswith('data:image/png;base64,') and hashlib.sha256(base64.b64decode(i['src'].split(',',1)[1])).hexdigest() in assets and i.get('alt') for i in imgs)
  ck('HTML figure identity '+stem,good and len(imgs)==int(r['figures']),str(len(imgs)))
  ck('HTML R chunk count '+stem,len(s.select('pre.sourceCode.r'))==int(r['visible_chunks']),str(len(s.select('pre.sourceCode.r'))))
  ck('HTML no external scripts '+stem,not any(x.get('src','').startswith(('http:','https:','//')) for x in s.find_all('script')))
  d=fitz.open(pdf);pages+=len(d);ntext=0;empty=[];outside=[];replacement=[]
  for i,pg in enumerate(d):
   t=pg.get_text();ntext+=len(t);bounds=pg.rect
   if not t.strip():empty.append(i+1)
   if '\ufffd' in t:replacement.append(i+1)
   for b in pg.get_text('dict')['blocks']:
    if b['type']!=0:continue
    for line in b['lines']:
     for span in line['spans']:
      x0,y0,x1,y1=span['bbox']
      if x0<-2 or y0<-2 or x1>bounds.width+2 or y1>bounds.height+2:outside.append(i+1)
  ck('PDF readable '+stem,len(d)>0 and ntext>100 and not empty,f'{len(d)} pages; {ntext} characters; empty={empty}')
  ck('PDF page bounds '+stem,not outside,f'outside-page text={sorted(set(outside))}')
  ck('PDF text replacement characters '+stem,not replacement,str(replacement))
  # sample first page of every document, plus one middle page of the integrative editions and ODE chapter
  for idx in ([0,len(d)//2] if stem.startswith(('v42','v20')) else [0]):
   pg=d[idx];pix=pg.get_pixmap(matrix=fitz.Matrix(.50,.50),alpha=False);im=Image.frombytes('RGB',(pix.width,pix.height),pix.samples);im.thumbnail((220,310));thumbs.append((stem[:24]+f' p{idx+1}',im))
  reports.append([stem,len(d),ntext,len(imgs),len(s.find_all('math')),','.join(map(str,sorted(set(outside)))),','.join(map(str,replacement))]);d.close()
 # Audit every local HTML hyperlink and anchor (external addresses are not checked).
 files=list(out.rglob('*.html'));anchor_cache={};seen=0
 for h in files:
  s=BeautifulSoup(h.read_text(encoding='utf-8'),'html.parser');anchor_cache[h.resolve()]={x['id'] for x in s.find_all(id=True)}|{x['name'] for x in s.find_all('a',attrs={'name':True})}
 for h in files:
  s=BeautifulSoup(h.read_text(encoding='utf-8'),'html.parser')
  for a in s.find_all('a',href=True):
   url=a['href'];u=urlsplit(url)
   if u.scheme or u.netloc:continue
   seen+=1;target=(h.parent/unquote(u.path)).resolve() if u.path else h.resolve()
   if not target.is_file():broken.append([str(h.relative_to(out)),url,'file missing'])
   elif u.fragment and target.suffix=='.html' and unquote(u.fragment) not in anchor_cache.get(target,set()):broken.append([str(h.relative_to(out)),url,'anchor missing'])
 ck('Local links',not broken,f'{seen} checked; {len(broken)} unresolved');ck('139 embedded images',figures==139,str(figures))
 for name in ['inst/infographics/nlrFlow_infographics_EN.pdf','inst/infographics/nlrFlow_infographics_EN.html','inst/cheatsheets/nlrFlow_cheatsheets_EN.pdf']:
  target=out/('infographics' if '/infographics/' in name else 'cheatsheets')/Path(name).name;ck('canonical asset '+name,sha(root/name)==sha(target))
 for name,header,data in [('static_checks.csv',['check','status','detail'],checks),('pdf_preflight.csv',['vignette','pages','text_chars','embedded_figures_html','mathml_elements','outside_page_text','replacement_char_pages'],reports),('local_link_issues.csv',['document','href','issue'],broken)]:
  with (audit/name).open('w',encoding='utf-8',newline='') as f:w=csv.writer(f);w.writerow(header);w.writerows(data)
 for k in range(0,len(thumbs),12):
  block=thumbs[k:k+12];sheet=Image.new('RGB',(4*245,3*340),'#e5ebef');draw=ImageDraw.Draw(sheet)
  for j,(label,im) in enumerate(block):
   x=(j%4)*245;y=(j//4)*340;sheet.paste(im,(x+10,y+22));draw.text((x+8,y+4),label,fill='#17324d')
  sheet.save(preview/f'contact{k//12}.png')
 print(f'PDF pages {pages}; figures {figures}; HTML pages {len(files)}; local links {seen}; broken {len(broken)}; checks {sum(c[1]=="PASS" for c in checks)}/{len(checks)}; outside-page text {sum(bool(r[-2]) for r in reports)}; replacement chars {sum(bool(r[-1]) for r in reports)}')
 for c in checks:
  if c[1]!='PASS':print('FAIL',c)
 for b in broken[:30]:print('LINK',b)
if __name__=='__main__':
 a=argparse.ArgumentParser();a.add_argument('--root',type=Path,default=Path('.'));a.add_argument('--out',type=Path,required=True);a.add_argument('--preview',type=Path,required=True);x=a.parse_args();main(x.root,x.out,x.preview)
