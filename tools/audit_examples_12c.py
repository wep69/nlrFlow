#!/usr/bin/env python3
"""Lexical example audit: NOT an R parser, execution, or scientific acceptance."""
from pathlib import Path
import re,csv,collections,hashlib
from infrastructure_exports import scientific_exports
root=Path(__file__).resolve().parents[1]
out=root/'inst/metadata/editorial_12C';out.mkdir(exist_ok=True)

def example_body(text):
    start=text.index('\\examples{')+len('\\examples{'); depth=1; i=start
    while depth:
        c=text[i]
        if c=='\\' and i+1<len(text) and text[i+1] in '{}%': i+=2;continue
        if c=='{':depth+=1
        if c=='}':depth-=1
        i+=1
    return text[start:i-1].strip('\n')

def masked(s):
    # Keep offsets. Replace comments and quoted strings, respecting escapes.
    ans=list(s); quote=None; comment=False; i=0
    while i<len(s):
        c=s[i]
        if comment:
            if c=='\n':comment=False
            else:ans[i]=' '
        elif quote:
            if c=='\\' and i+1<len(s):ans[i]=ans[i+1]=' ';i+=2;continue
            ans[i]=' ' if c!='\n' else '\n'
            if c==quote:quote=None
        elif c=='#':comment=True;ans[i]=' '
        elif c in ('"',"'",'`'):quote=c;ans[i]=' '
        i+=1
    return ''.join(ans)

def unguard(body):
    # All current public guarded topics wrap the entire body. Refuse anything else.
    if body.startswith('\\dontrun{') or body.startswith('\\donttest{'):
        body=body[body.index('{')+1:].strip()
        assert body.endswith('}');body=body[:-1].strip()
    if re.search(r'\\(?:dontrun|donttest|dontshow|testonly)\{',body):raise ValueError('Nested Rd control: native Rd conversion needed')
    return body.replace(r'\%', '%').replace(r'\{','{').replace(r'\}','}')

def calls(body,fn):
    mask=masked(body); matches=[]
    for m in re.finditer(r'\b'+re.escape(fn)+r'\s*\(',mask):
        depth=1;j=m.end()
        while depth and j<len(mask):
            if mask[j]=='(':depth+=1
            elif mask[j]==')':depth-=1
            j+=1
        if depth:raise ValueError((fn,'unbalanced call'))
        matches.append((m.start(),j,body[m.start():j]))
    return matches

sources={f:f.read_text() for f in (root/'R').glob('*.R')}
# Scope notes are explicit; inspection and adapter fixtures do not count as fitted experiments.
inspection={'nl_capabilities','nl_doctor','nl_models','nl_model_info','nl_data','nl_teach','nl_tutor','nl_sciml_available','nl_sciml_info','nl_sciml_setup'}
fixtures={'nl_error_decompose','nl_missing_physics','nl_sciml_diagnose','nl_sciml_interpret'}
backend={
'nl_bayes':'brms;Stan/CmdStan', 'nl_bayes_compare':'brms;posterior;loo;Stan/rstan','nl_bayes_diagnose':'brms;posterior;Stan/rstan','nl_ppcheck':'brms;Stan/rstan',
'nl_bayes_rtmb':'BayesRTMB;RTMB','nl_ad':'RTMB','nl_rtmb':'RTMB','nl_dynamic':'nlmixr2;rxode2','nl_ode_solve':'deSolve','nl_ode_fit':'deSolve','nl_ode_sensitivity':'deSolve','nl_quantile':'quantreg','nl_quantile_mixed':'qrNLMM','nl_robust':'robustbase','nl_mixed':'nlme','nl_saemix':'saemix','nl_state_space':'ctsmTMB','nl_confregion':'nlstools','nl_global_start':'GA','nl_multistart':'nls.multstart;minpack.lm','nl_surrogate':'DiceKriging (GP cases)','nl_surrogate_validate':'DiceKriging (GP cases)','nl_gp_discrepancy':'DiceKriging','nl_symbolic':'reticulate;PySR/Python or Julia;SymbolicRegression','nl_plot':'ggplot2','nl_plot_diagnostics':'ggplot2;patchwork optional','nl_save_plot':'ggplot2;graphics devices'}
rows=[]; scenarios=[]; code_dir=out/'example_scripts';code_dir.mkdir(exist_ok=True)
for fn in sorted(scientific_exports(root)):
    text=(root/'man'/f'{fn}.Rd').read_text();raw=example_body(text);body=unguard(raw); hits=calls(body,fn)
    # Preserve whole topic source for native parser, including its dependencies between calls.
    (code_dir/f'{fn}.R').write_text(body+'\n',encoding='utf-8')
    src=[]
    for f,t in sources.items():
        m=re.search(r'^'+re.escape(fn)+r'\s*<-\s*function\s*\(',t,re.M)
        if m:
            lines=t[:m.start()].splitlines();i=len(lines)-1
            while i>=0 and lines[i].startswith("#'"):i-=1
            b=lines[i+1:]; ex=[]; active=False
            for line in b:
                l=line[2:].lstrip(' ')
                if l=='@examples':active=True;continue
                if active and l.startswith('@'):break
                if active:ex.append(l)
            src.append((f.name,'\n'.join(ex).strip()))
    sync=len(src)==1 and re.sub(r'\s+','',src[0][1].replace(r'\%','%'))==re.sub(r'\s+','',raw.replace(r'\%','%'))
    previous=0; modes=[]
    for k,(a,b,call) in enumerate(hits,1):
        context=body[previous:b]; previous=b
        ds=sorted(set(re.findall(r'nl_data\([\s]*["\']([^"\']+)["\']',context)))
        mode=('inspection' if fn in inspection else 'adapter fixture' if fn in fixtures or 'structure(list' in context else 'dry-run contract' if 'dry_run=TRUE' in call or 'dry_run = TRUE' in call else 'negative control' if fn=='nl_lrt' and 'f0,f0' in call else 'scientific application candidate')
        modes.append(mode)
        scenarios.append(dict(function=fn,scenario=k,source_line=body[:a].count('\n')+1,mode=mode,dataset_mentions=';'.join(ds),call=' '.join(call.split()),setup_excerpt=' '.join(context.split())[:750],guarded=str('\\dontrun{' in raw or '\\donttest{' in raw).lower(),backend=backend.get(fn,'see package and upstream fit requirements'),semantic_status='requires native and scientific review',runtime='NOT RUN'))
    distinct=len(set(' '.join(c.split()) for _,_,c in hits))
    rows.append(dict(function=fn,actual_calls=len(hits),distinct_call_texts=distinct,comment_excluding_minimum='PASS' if len(hits)>=3 else 'FAIL',guarded=str('\\dontrun{' in raw or '\\donttest{' in raw).lower(),roxygen_sync='MATCH' if sync else 'REVIEW',modes=';'.join(sorted(set(modes))),backend=backend.get(fn,'see package and upstream fit requirements'),semantic_acceptance='PENDING',runtime='NOT RUN',script_sha256=hashlib.sha256((code_dir/f'{fn}.R').read_bytes()).hexdigest()))
for path,data in [(out/'function_example_audit.csv',rows),(out/'scenario_inventory.csv',scenarios)]:
    with path.open('w',newline='',encoding='utf-8') as f:w=csv.DictWriter(f,fieldnames=list(data[0]));w.writeheader();w.writerows(data)
print('Scientific functions:',len(rows))
print('Real calls:',sum(r['actual_calls'] for r in rows))
print('Minimum three calls:',sum(r['actual_calls']>=3 for r in rows),'/',len(rows))
print('Guarded topics:',sum(r['guarded']=='true' for r in rows))
print('Roxygen matches (whitespace-normalized):',sum(r['roxygen_sync']=='MATCH' for r in rows),'/',len(rows))
print('Review source differences:',[r['function'] for r in rows if r['roxygen_sync']!='MATCH'])
print('Modes:',dict(collections.Counter(r['mode'] for r in scenarios)))
print('Native execution and scientific acceptance: NOT RUN / PENDING')
assert len(rows)==93 and all(r['actual_calls']>=3 for r in rows)
