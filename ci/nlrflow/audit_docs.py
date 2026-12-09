#!/usr/bin/env python3
"""Read-only documentation triage; no execution of package or website code."""
import argparse, csv, hashlib, json, re, shutil, sys
from collections import Counter
from pathlib import Path
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote
import tinycss2

EXPECTED={'interfaces':100,'rd_topics':124,'vignettes':48,'infographics':40,'cheatsheets':10,'library_files':523}

def files(root):
    if not root.is_dir(): raise ValueError(f'Missing directory: {root}')
    if root.is_symlink(): raise ValueError(f'Symlink: {root}')
    out=[]
    for p in sorted(root.rglob('*')):
        if p.is_symlink(): raise ValueError(f'Symlink: {p}')
        if p.is_file(): out.append(p)
    return out

def sha(p):
    with p.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()

def inventory(root):
    return {p.relative_to(root).as_posix():sha(p) for p in files(root)}

def csvout(p, fields, rows):
    with p.open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=fields); w.writeheader(); w.writerows(rows)

class Page(HTMLParser):
    def __init__(self): super().__init__(convert_charrefs=True); self.refs=[]; self.ids=Counter(); self.css=[]; self.review=[]; self.style=False
    def handle_starttag(self,tag,attrs):
        a=dict(attrs)
        if a.get('id'): self.ids[a['id']]+=1
        if tag=='a' and a.get('name') and a.get('name')!=a.get('id'): self.ids[a['name']]+=1
        if tag=='base' and a.get('href'): self.review.append('base href requires browser-aware review')
        for k in ('href','src','poster','data','xlink:href'):
            if a.get(k) and (k!='data' or tag=='object'): self.refs.append((k,a[k]))
        if a.get('srcset'):
            # Ordinary comma-separated URLs; data URLs may contain commas and need manual review.
            if 'data:' in a['srcset'].lower(): self.review.append('srcset with data URL: manual review')
            else:
                self.refs.extend(('srcset',s.strip().split()[0]) for s in a['srcset'].split(',') if s.strip())
        if a.get('style'): self.css.append(a['style'])
        if tag=='style': self.style=True
    def handle_endtag(self,tag):
        if tag=='style': self.style=False
    def handle_data(self,data):
        if self.style: self.css.append(data)

def css_urls(tokens):
    for t in tokens:
        if t.type=='url': yield t.value
        elif t.type=='function' and t.lower_name=='url':
            a=[v for v in t.arguments if v.type not in ('whitespace','comment')]
            if len(a)==1 and a[0].type=='string': yield a[0].value
        elif t.type=='at-rule' and t.lower_at_keyword=='import':
            a=[v for v in t.prelude if v.type not in ('whitespace','comment')]
            if a and a[0].type=='string': yield a[0].value
        for attr in ('content','arguments','prelude','value'):
            v=getattr(t,attr,None)
            if isinstance(v,list): yield from css_urls(v)

def scan_site(root):
    fs=files(root); pages={}; refs=[]; flags=[]
    def flag(p,k,v): flags.append(dict(path=p.relative_to(root).as_posix(),kind=k,detail=v))
    for p in fs:
        if p.suffix.lower() in ('.html','.htm'):
            x=Page(); x.feed(p.read_text(encoding='utf-8-sig')); x.close(); pages[p]=x
            for k,v in x.refs: refs.append((p,k,v))
            for c in x.css:
                refs.extend((p,'inline-css',v) for v in css_urls(tinycss2.parse_component_value_list(c)))
                refs.extend((p,'inline-css-import',v) for v in css_urls(tinycss2.parse_stylesheet(c,skip_comments=True,skip_whitespace=True)))
            for i,n in x.ids.items():
                if n>1: flag(p,'duplicate-anchor',i)
            for r in x.review: flag(p,'manual-review',r)
        elif p.suffix.lower()=='.css':
            refs.extend((p,'css',v) for v in css_urls(tinycss2.parse_stylesheet(p.read_text(encoding='utf-8-sig'),skip_comments=True,skip_whitespace=True)))
    external=set(); checked=set()
    for p,k,v in refs:
        if (p,k,v) in checked: continue
        checked.add((p,k,v))
        try: u=urlsplit(v)
        except ValueError: flag(p,'invalid-url',v); continue
        if u.scheme or u.netloc:
            if u.scheme in ('http','https') or u.netloc: external.add(v)
            elif u.scheme not in ('data','mailto','tel'): flag(p,'manual-review',v)
            continue
        path=unquote(u.path); frag=unquote(u.fragment)
        if '\\' in path: flag(p,'manual-review',v); continue
        target=((root/path.lstrip('/')) if path.startswith('/') else (p.parent/path if path else p)).resolve()
        if not target.is_relative_to(root.resolve()): flag(p,'outside-site',v); continue
        if target.is_dir(): target=target/'index.html'
        if not target.is_file(): flag(p,'missing-resource',v); continue
        if frag and target in pages and frag not in pages[target].ids and not frag.startswith(':~:text='): flag(p,'missing-anchor',v)
    return {'html_pages':len(pages),'css_files':sum(p.suffix.lower()=='.css' for p in fs),'references_checked':len(checked),'external_urls':len(external)}, flags, sorted(external)

def source_scan(root):
    fs=files(root); d=(root/'DESCRIPTION').read_text(encoding='utf-8-sig')
    if not re.search(r'^Package:\s*nlrFlow\s*$',d,re.M): raise ValueError('Expected Package: nlrFlow')
    version=re.search(r'^Version:[ \t]*([^\r\n]+)',d,re.M)
    if not version or not (root/'NAMESPACE').is_file(): raise ValueError('Missing version or NAMESPACE')
    rd=[]; vig=[]
    for p in fs:
        rel=p.relative_to(root).as_posix()
        if rel.startswith('man/') and p.suffix=='.Rd':
            s=p.read_text(encoding='utf-8-sig'); names=re.findall(r'\\name\{([^{}]+)\}',s); aliases=re.findall(r'\\alias\{([^{}]+)\}',s)
            rd.append(dict(path=rel,topic=';'.join(names),aliases=';'.join(aliases),examples_block=bool(re.search(r'\\examples\s*\{',s)),dontrun=len(re.findall(r'\\dontrun\s*\{',s)),donttest=len(re.findall(r'\\donttest\s*\{',s))))
        if rel.startswith('vignettes/') and p.suffix.lower() in ('.rmd','.qmd','.rnw','.rtex'):
            s=p.read_text(encoding='utf-8-sig')
            vig.append(dict(path=rel,topic=rel.rsplit('.',1)[0],r_chunks_heuristic=len(re.findall(r'^\s*```\{r(?:[ ,}]|$)|^<<.*>>=',s,re.M)),eval_false_heuristic=len(re.findall(r'\beval\s*[:=]\s*(?:FALSE|false|F)\b',s)),engine_declared='VignetteEngine' in s))
    return version.group(1).strip(),rd,vig

def catalogue(root):
    rows=[]
    for p in files(root):
        if p.suffix.lower() not in ('.html','.htm','.pdf','.svg','.png','.jpg','.jpeg'): continue
        rel=p.relative_to(root).as_posix(); lower=rel.lower(); category='unclassified'
        for k,pattern in [('infographic',r'infogra'),('cheatsheet',r'cheat.?sheet'),('vignette',r'vignette|vinheta|(^|/)articles?/'),('manual',r'manual|(^|/)reference/')]:
            if re.search(pattern,lower): category=k; break
        # Candidate pairing only. Same directory and basename, never assert uniqueness across directories.
        rows.append(dict(path=rel,category=category,candidate_id=rel.rsplit('.',1)[0],format=p.suffix.lower()[1:],sha256=sha(p)))
    return rows

def audit(source,library,site,out):
    out=out.resolve(); roots=[x.resolve() for x in (source,library,site) if x is not None]
    if any(out==x or out.is_relative_to(x) or x.is_relative_to(out) for x in roots): raise ValueError('Report must be outside input trees')
    out.mkdir(parents=True,exist_ok=False)
    summary={'status':'NOT_CERTIFIED','historical_counts':EXPECTED,'source':None,'library':None,'site':None,'limitations':['Static lexical inventory; not an R parser.','No JavaScript, browser accessibility, external URL requests, PDF rendering or native examples.','No automatic identity claim for candidate IDs.']}
    if source:
        version,rd,vig=source_scan(source); summary['source']={'version':version,'rd_files':len(rd),'vignette_source_candidates':len(vig),'rd_with_examples':sum(r['examples_block'] for r in rd)}
        csvout(out/'rd_inventory.csv',['path','topic','aliases','examples_block','dontrun','donttest'],rd)
        csvout(out/'vignette_inventory.csv',['path','topic','r_chunks_heuristic','eval_false_heuristic','engine_declared'],vig)
    if library:
        rows=catalogue(library); manifest=inventory(library); groups={}
        for r in rows: groups.setdefault((r['category'],r['candidate_id']),set()).add(r['format'])
        pairs=[dict(category=k[0],candidate_id=k[1],formats=';'.join(sorted(v)),html_pdf=('pdf' in v and bool(v&{'html','htm'}))) for k,v in sorted(groups.items())]
        csvout(out/'library_inventory.csv',['path','category','candidate_id','format','sha256'],rows); csvout(out/'format_pairs.csv',['category','candidate_id','formats','html_pdf'],pairs)
        (out/'library_manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8'); summary['library']={'files':len(manifest),'candidate_counts':dict(Counter(r['category'] for r in pairs)),'html_pdf_candidate_pairs':sum(r['html_pdf'] for r in pairs)}
        if site:
            staged=site/'nlrflow-library-12n/library'; summary['library']['published_matches']=staged.is_dir() and inventory(staged)==manifest
    if site:
        counts,flags,ext=scan_site(site); summary['site']={**counts,'flags':len(flags),'blocking_flags':sum(r['kind']!='manual-review' for r in flags),'required_indexes_missing':[n for n in ('index.html','reference/index.html','articles/index.html') if not (site/n).is_file()]}
        csvout(out/'site_flags.csv',['path','kind','detail'],flags); (out/'external_urls.txt').write_text('\n'.join(ext),encoding='utf-8')
    summary['runtime']={k:shutil.which(k) for k in ('R','Rscript','julia','pandoc','quarto','pdflatex')}
    (out/'summary.json').write_text(json.dumps(summary,indent=2,ensure_ascii=False)+'\n',encoding='utf-8'); return summary

def main():
    p=argparse.ArgumentParser(); [p.add_argument('--'+x,type=Path) for x in ('source','library','site')]; p.add_argument('--out',required=True,type=Path); a=p.parse_args()
    try: s=audit(a.source,a.library,a.site,a.out); print(json.dumps(s,indent=2)); return 1 if not all(s[x] is not None for x in ('source','library','site')) or s['site']['blocking_flags'] or s['site']['required_indexes_missing'] or not s['library']['published_matches'] else 0
    except (OSError,ValueError) as e: print(e,file=sys.stderr); return 2
if __name__=='__main__': sys.exit(main())
