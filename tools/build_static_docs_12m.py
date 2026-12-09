#!/usr/bin/env python3
"""Render source Rmd without evaluation. Python 3, PyYAML, Pandoc, XeLaTeX."""
import argparse, concurrent.futures as cf,csv,re,subprocess
from pathlib import Path
import yaml
CSS='''body{max-width:1000px;margin:2rem auto;padding:0 1.4rem;color:#17324d;background:white;font:16px/1.6 system-ui,sans-serif}h1,h2,h3{line-height:1.25;color:#17324d}h1{border-bottom:3px solid #007c83;padding-bottom:.4em}a{color:#00636a}pre{background:#f2f5f6;padding:.8em;overflow:auto;white-space:pre-wrap;overflow-wrap:anywhere;font-size:.86em}code{font-family:monospace}table{border-collapse:collapse;width:100%;font-size:.9em}td,th{border:1px solid #c9d6df;padding:.4em;text-align:left;vertical-align:top;overflow-wrap:anywhere}th{background:#e9f3f2}img{max-width:100%;height:auto}figure{margin:1em 0}figcaption{font-size:.88em}nav{border-left:4px solid #007c83;padding-left:1em}math[display=block]{overflow:auto}'''
NOTICE='Static editorial edition, nlrFlow 0.12.0.9024. No R code, inline expression, model or optional backend was executed. Code is for reading; figures are previously prepared teaching illustrations. Native validation remains pending.'
NOTICE_PT='Edição editorial estática, nlrFlow 0.12.0.9024. Nenhum bloco ou expressão R, ajuste ou backend opcional foi executado. As figuras são ilustrações didáticas previamente preparadas. A validação nativa permanece pendente.'
def convert_source(p,root):
    s=p.read_text(encoding='utf-8'); parts=s.split('---',2); assert not parts[0].strip(); meta=yaml.safe_load(parts[1]); body=parts[2]; pt=p.stem.endswith('-pt')
    counts={'chunks':0,'figures':0,'visible_chunks':0,'inline_r':0}
    def chunk(m):
        opt,code=m.group(1),m.group(2);counts['chunks']+=1
        if 'infographic-path-12l6' in opt: return '\n'
        if 'infographic-' in opt and '12l6' in opt:
            name=re.search(r'\.nlrflow_figure_path_12l6\("([^\"]+)"\)',code).group(1)
            cap=re.search(r'fig\.cap="((?:\\.|[^"\\])*)"',opt).group(1).replace('\\"','"')
            alt=re.search(r'fig\.alt="((?:\\.|[^"\\])*)"',opt).group(1).replace('\\"','"')
            asset=root/'inst/infographics/png'/name;assert asset.is_file(),asset
            counts['figures']+=1
            return '\n!['+cap.replace('[','\\[').replace(']','\\]')+']('+asset.as_posix()+'){width=95%}\n\n'+('Descrição: ' if pt else 'Description: ')+alt+'\n\n'
        counts['visible_chunks']+=1
        return '\n```r\n# Original chunk: '+opt+'\n'+code+'\n```\n'
    body=re.sub(r'^```\{r([^\n]*)\}[ \t]*\n(.*?)\n```[ \t]*$',chunk,body,flags=re.M|re.S)
    # Two presentation-only normalizations; original source remains byte-identical.
    if p.stem == 'v03-okra-case-study':
        body=re.sub(r'(?m)^# Bayesian alternatives can be diagnosed and compared after fitting:\n# nl_bayes_diagnose[^\n]*\n# nl_bayes_compare[^\n]*$',lambda m:'\n```text\n'+m.group(0)+'\n```\n',body)
    if p.stem == 'v15-state-of-the-art':
        body=re.sub(r'(?<=, )(https://doi\.org/[^)\s]+)(?=\))',r'<\1>',body)
    counts['inline_r']=len(re.findall(r'`r\s+[^`]+`',body))
    metadata={'title':meta['title'],'lang':'pt-BR' if pt else 'en','subtitle':'Static editorial edition | 0.12.0.9024' if not pt else 'Edição editorial estática | 0.12.0.9024'}
    if meta.get('bibliography'): metadata['bibliography']=str(root/'vignettes'/meta['bibliography'])
    return '---\n'+yaml.safe_dump(metadata,allow_unicode=True,sort_keys=False)+'---\n\n**'+(NOTICE_PT if pt else NOTICE)+'**\n\n'+body,counts,meta

def run(cmd,cwd):
    p=subprocess.run(cmd,cwd=cwd,capture_output=True,text=True,encoding='utf-8',errors='replace');return p.returncode,p.stderr

def render_one(p,root,out,work):
    md,counts,meta=convert_source(p,root);f=work/(p.stem+'.md');f.write_text(md,encoding='utf-8')
    dest=out/'vignettes';dest.mkdir(exist_ok=True,parents=True)
    common=['pandoc',str(f),'--from=markdown+tex_math_single_backslash','--standalone','--toc','--toc-depth=2']+(['--citeproc'] if meta.get('bibliography') else [])
    h=dest/(p.stem+'.html');pdf=dest/(p.stem+'.pdf')
    hc,hl=run(common+['--mathml','--embed-resources','--css',str(work/'style.css'),'-o',str(h)],root)
    layout=['--lua-filter',str(root/'tools/static_table_layout_12m.lua')] if p.stem.startswith('v42-') else []
    pc,pl=run(common+layout+['--pdf-engine=xelatex','-V','geometry:margin=20mm','-V','papersize:a4','-V','fontsize=10pt','-V','mainfont=DejaVu Serif','-V','sansfont=DejaVu Sans','-V','monofont=DejaVu Sans Mono','-V','colorlinks=true','-H',str(work/'header.tex'),'-o',str(pdf)],root)
    (work/(p.stem+'.log')).write_text('HTML\n'+hl+'\nPDF\n'+pl,encoding='utf-8')
    return {'file':p.name,'title':meta['title'],**counts,'html_status':'PASS' if hc==0 and h.is_file() else 'FAIL','pdf_status':'PASS' if pc==0 and pdf.is_file() else 'FAIL','html_warnings':hl.count('[WARNING]'),'pdf_warnings':pl.count('[WARNING]'),'native':'NOT RUN'}

def main():
    a=argparse.ArgumentParser();a.add_argument('--root',type=Path,default=Path('.'));a.add_argument('--out',type=Path,required=True);a.add_argument('--work',type=Path,required=True);a.add_argument('--workers',type=int,default=4);a.add_argument('--select',nargs='*');args=a.parse_args();root=args.root.resolve();out=args.out.resolve();work=args.work.resolve();work.mkdir(parents=True,exist_ok=True);out.mkdir(parents=True,exist_ok=True)
    (work/'style.css').write_text(CSS);(work/'header.tex').write_text(r'''\usepackage{fvextra}
\usepackage{xurl}
\AtBeginDocument{\DefineVerbatimEnvironment{Highlighting}{Verbatim}{commandchars=\\\{\},breaklines,breakanywhere,fontsize=\small}}
\setlength{\emergencystretch}{3em}
''')
    paths=sorted((root/'vignettes').glob('*.Rmd'));paths=[p for p in paths if not args.select or p.stem in args.select];rows=[]
    with cf.ThreadPoolExecutor(max_workers=args.workers) as ex:
        for future in cf.as_completed([ex.submit(render_one,p,root,out,work) for p in paths]):
            try:
                row=future.result();rows.append(row);print(row['file'],row['html_status'],row['pdf_status'],row['pdf_warnings'],flush=True)
            except Exception as e:print('ERROR',repr(e),flush=True)
    rows.sort(key=lambda r:r['file']);
    with (out/'render_inventory.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
    if len(rows)!=len(paths) or any(r['html_status']!='PASS' or r['pdf_status']!='PASS' for r in rows):raise SystemExit(1)
if __name__=='__main__':main()
