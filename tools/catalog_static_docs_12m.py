#!/usr/bin/env python3
"""Build offline documentation index and faithful Rd source views (not R help)."""
from pathlib import Path
import argparse,csv,html,re,shutil,urllib.parse
from build_static_docs_12m import CSS
E=html.escape

def page(title,body):
    return '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>'+E(title)+'</title><style>'+CSS+'</style></head><body><h1>'+E(title)+'</h1>'+body+'</body></html>'
def rows(p):
    with p.open(encoding='utf-8-sig',newline='') as f:return list(csv.DictReader(f))
def link(path,label):return '<a href="'+E(path,quote=True)+'">'+E(label)+'</a>'
def table(headers,rs):return '<table><thead><tr>'+''.join('<th scope="col">'+E(x)+'</th>' for x in headers)+'</tr></thead><tbody>'+''.join('<tr>'+''.join('<td>'+x+'</td>' for x in r)+'</tr>' for r in rs)+'</tbody></table>'
def main(root,out):
    root=root.resolve();out=out.resolve();out.mkdir(exist_ok=True,parents=True)
    for d in ['manuals','source/vignettes','source/man','references','support','infographics','cheatsheets','audit']:(out/d).mkdir(parents=True,exist_ok=True)
    man=[]
    for p in sorted((root/'man').glob('*.Rd')):
        s=p.read_text(encoding='utf-8'); title=re.search(r'^\\title\{(.*?)\}',s,re.M|re.S);title=title.group(1).replace('\n',' ') if title else p.stem
        aliases=[x.replace('\\%','%') for x in re.findall(r'^\\alias\{([^\n]+?)\}',s,re.M)]
        (out/'manuals'/f'{p.stem}.html').write_text(page(title,'<p>'+link('../index.html','Documentation home')+' · '+link('../source/man/'+p.name,'Original Rd file')+'</p><p><strong>Static source view.</strong> This is an exact text view of the Rd source; Rd commands are not evaluated or formatted as native R help.</p><p>Aliases: '+E(', '.join(aliases))+'</p><pre>'+E(s)+'</pre>'),encoding='utf-8')
        shutil.copy2(p,out/'source/man'/p.name);man.append((p.name,title,aliases))
    for p in (root/'vignettes').glob('*.Rmd'):shutil.copy2(p,out/'source/vignettes'/p.name)
    shutil.copy2(root/'vignettes/references.bib',out/'source/vignettes/references.bib')
    for p in (root/'references').glob('*'):
        if p.is_file():shutil.copy2(p,out/'references'/p.name)
    shutil.copy2(root/'inst/metadata/reference_metadata.csv',out/'references/reference_metadata.csv')
    for name in ['README.md','DESCRIPTION','OFFLINE_INSTALL.md','LOCAL_VALIDATION.md','SCIML_BACKEND.md','BACKEND_MAP.md','VALIDATION_12L_6.md','VALIDATION_12M.md']:
        if (root/name).exists():shutil.copy2(root/name,out/'support'/name)
    shutil.copy2(root/'inst/metadata/validation_11G/11G_backlog_update.csv',out/'support/11G_backlog_update.csv')
    for p in (root/'inst/cheatsheets').iterdir():
        if p.is_file():shutil.copy2(p,out/'cheatsheets'/p.name)
    for p in sorted((root/'cheatsheet/pdf').glob('CS*.pdf')):
        shutil.copy2(p,out/'cheatsheets'/p.name)
    shutil.copy2(root/'cheatsheet/content.md',out/'cheatsheets/content.md')
    for name in ['nlrFlow_infographics_EN.pdf','nlrFlow_infographics_EN.html']:
        shutil.copy2(root/'inst/infographics'/name,out/'infographics'/name)
    shutil.copytree(root/'inst/infographics',out/'infographics/assets',dirs_exist_ok=True,ignore=shutil.ignore_patterns('*.pdf','*.html'))
    shutil.copy2(root/'inst/metadata/editorial_12L_6/figure_manifest.csv',out/'infographics/figure_manifest.csv')
    render=rows(out/'render_inventory.csv'); api=rows(root/'inst/metadata/editorial_12I/api_crosswalk.csv');models=rows(root/'inst/cheatsheets/model_index.csv'); refs=rows(root/'inst/metadata/reference_metadata.csv')
    for p in [root/'inst/metadata/editorial_12I/api_crosswalk.csv',root/'inst/cheatsheets/model_index.csv']:shutil.copy2(p,out/'audit'/p.name)
    vigrows=[]
    for r in render:
        stem=Path(r['file']).stem;h='vignettes/'+stem+'.html';p='vignettes/'+stem+'.pdf';assert (out/h).exists() and (out/p).exists()
        vigrows.append([E(stem),E(r['title']),link(h,'HTML'),link(p,'PDF'),link('source/vignettes/'+r['file'],'Rmd')])
    apirs=[]
    for r in api:
        m=Path(r['manual']).stem;assert (out/'manuals'/f'{m}.html').exists(),r
        apirs.append([E(r['function']),E(r['category']),link('manuals/'+m+'.html',r['manual_title'])])
    manrs=[[link('manuals/'+Path(n).stem+'.html',n),E(t),E(', '.join(a))] for n,t,a in man]
    modelrs=[[E(r['model']),E(r['landmark']),E(r['caution'])] for r in models]
    refrs=[[E(r['authors']),E(r['year']),E(r['title']),link(r['url'],r['doi'] or 'source') if r['url'].startswith(('https://','http://')) else E(r['doi'])] for r in refs]
    body='<p><strong>Development 0.12.0.9024 · Static editorial edition.</strong> All R examples remain unexecuted; the original Rmd and Rd are supplied. The PDF pages contain vector mathematical notation and pre-existing teaching figures, not new fitted outputs.</p><nav><p>'+ ' · '.join(link('#'+a,b) for a,b in [('vignettes','48 vignettes'),('api','100 public interfaces'),('models','24 models'),('manuals','124 Rd source views'),('visual','Visual materials'),('references','Bibliography'),('support','Installation and validation')])+'</p></nav>'
    body+='<h2 id="vignettes">Vignettes</h2>'+table(['File','Title','Read','Print','Source'],vigrows)
    body+='<h2 id="api">Public interfaces</h2>'+table(['Interface','Category','Manual source view'],apirs)
    body+='<h2 id="models">Model registry</h2>'+table(['Model','Landmark','Caution'],modelrs)
    body+='<h2 id="manuals">Manual topics</h2>'+table(['Rd','Title','Aliases'],manrs)
    body+='<h2 id="visual">Visual materials</h2><p>'+link('cheatsheets/nlrFlow_cheatsheets_EN.pdf','10 cheatsheets (PDF)')+' · '+link('infographics/nlrFlow_infographics_EN.pdf','40 infographics (PDF)')+' · '+link('infographics/nlrFlow_infographics_EN.html','Infographic atlas (offline HTML)')+'</p><p>'+ ' · '.join(link('cheatsheets/'+p.name,p.stem) for p in sorted((out/'cheatsheets').glob('CS*.pdf')))+'</p>'
    body+='<h2 id="references">Reference registry</h2><p>Existing package metadata, reproduced without new external verification. Additional references in individual vignettes are retained there. '+link('references/references.bib','BibTeX')+' · '+link('references/references.ris','RIS')+' · '+link('references/reference_metadata.csv','CSV')+'</p>'+table(['Authors','Year','Title','DOI / source'],refrs)
    body+='<h2 id="support">Installation and validation</h2><ul>'+''.join('<li>'+link('support/'+p.name,p.name)+'</li>' for p in sorted((out/'support').iterdir()))+'</ul><p>'+link('render_inventory.csv','Static rendering inventory')+'</p>'
    (out/'index.html').write_text(page('nlrFlow | Documentation library',body),encoding='utf-8')
    print(f'{len(render)} vignettes; {len(man)} Rd source views; {len(api)} interfaces; {len(models)} models; {len(refs)} reference registry records')
if __name__=='__main__':
    a=argparse.ArgumentParser();a.add_argument('--root',type=Path,default=Path('.'));a.add_argument('--out',type=Path,required=True);x=a.parse_args();main(x.root,x.out)
