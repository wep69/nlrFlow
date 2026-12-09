#!/usr/bin/env python3
"""Integrated static audit; never executes R/Julia. Optional output directory."""
import re, csv, hashlib, sys, json, subprocess
from pathlib import Path
from decimal import Decimal
from collections import Counter
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]) if len(sys.argv)>1 else None
if out: out.mkdir(parents=True,exist_ok=True)

def mask(t):
    a=list(t); q=None; esc=False; comment=False
    for i,c in enumerate(t):
        if comment:
            if c=='\n':comment=False
            else:a[i]=' '
        elif q:
            if c!='\n':a[i]=' '
            if esc:esc=False
            elif c=='\\':esc=True
            elif c==q:q=None
        elif c in "\"'`":q=c;a[i]=' '
        elif c=='#':comment=True;a[i]=' '
    return ''.join(a)
def close(t,i):
    stack=[]; pair={')':'(',']':'[','}':'{'}
    for j in range(i,len(t)):
        c=t[j]
        if c in '([{':stack.append(c)
        elif c in pair:
            if not stack or stack.pop()!=pair[c]:raise ValueError(f'unbalanced at {j}')
            if not stack:return j
    raise ValueError('unclosed')
def splitargs(t):
    m=mask(t); dep=0; start=0; a=[]
    for i,c in enumerate(m+','):
        if c in '([{':dep+=1
        elif c in ')]}':dep-=1
        elif c==',' and dep==0:
            x=t[start:i].strip(); start=i+1
            if x:a.append(x)
    return a
def canon(t):
    m=mask(t); patt=r'(?<![\w.])(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?(?![\w.])'
    for x in reversed(list(re.finditer(patt,m))):
        a,b=x.span(); t=t[:a]+str(Decimal(t[a:b]).normalize())+t[b:]
    # Preserve literal whitespace in strings; remove only syntactic whitespace.
    m=mask(t);return ''.join(c for i,c in enumerate(t) if not(c.isspace() and m[i]==c))
def section(t,k):
    # Rd balanced braces, including nested markup; not an Rd parser.
    m=re.search(r'\\'+k+r'\{',t)
    if not m:return ''
    dep=1
    for i in range(m.end(),len(t)):
        if i and t[i-1]=='\\':continue
        if t[i]=='{':dep+=1
        elif t[i]=='}':
            dep-=1
            if not dep:return t[m.end():i]
    return ''
def write(name,rows):
    if out and rows:
        with (out/name).open('w',newline='',encoding='utf-8-sig') as f:
            w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
ns=(root/'NAMESPACE').read_text(); exports=[x.strip('"') for x in re.findall(r'^export\((.*?)\)',ns,re.M)]
src={}; duplicates=[]
for p in sorted((root/'R').glob('*.R')):
    t=p.read_text(); msk=mask(t)
    for m in re.finditer(r'^([.\w]+)\s*<-\s*function\s*\(',msk,re.M):
        i=m.end()-1;j=close(msk,i);name=m[1]
        if name in src:duplicates.append(name)
        src[name]=(str(p.relative_to(root)),t.count('\n',0,m.start())+1,t[i+1:j])
rows=[]
for f in exports:
    p=root/'man'/('pipe.Rd' if f=='%>%' else f+'.Rd'); doc=p.read_text() if p.exists() else ''; usage=section(doc,'usage'); ex=section(doc,'examples'); val=section(doc,'value')
    if f=='%>%': form='lhs, rhs'; status='REEXPORT'; loc='NAMESPACE'
    else:
        loc,ln,form=src[f];loc+=f':{ln}'
        if usage:
            i=usage.index('(');j=close(mask(usage),i);rdform=usage[i+1:j].replace('\\%','%')
            status='MATCH' if list(map(canon,splitargs(form)))==list(map(canon,splitargs(rdform))) else 'REVIEW'
        else:status='MISSING'
    rx=r'(?<![\w.])'+re.escape(f)+r'\s*\(' if f!='%>%' else r'%>%'
    rows.append(dict(function=f,source=loc,formals=form,rd_usage=usage.strip(),signature_status=status,rd_value=bool(val.strip()),rd_mentions=len(re.findall(rx,ex)),rd_uncommented_mentions=len(re.findall(rx,mask(ex))),runtime='NOT RUN'))
write('01F8_api_audit.csv',rows)
tests=[]
for p in sorted((root/'tests/testthat').glob('test-*.R')):
    t=p.read_text();tests.append(dict(file=p.name,origin='01F' if re.search(r'01f[1-7]',p.name) else 'baseline',test_that_blocks=len(re.findall(r'\btest_that\s*\(',mask(t))),skip_calls=len(re.findall(r'\bskip\w*\s*\(',mask(t))),runtime='NOT RUN'))
write('01F8_test_inventory.csv',tests)
checks={'unique exports':len(exports)==len(set(exports))==90,'all local exports documented':all(r['signature_status']=='MATCH' for r in rows if r['function']!='%>%'),'no duplicate top-level functions':not duplicates,'all Rd returns present':all(r['rd_value'] for r in rows),'seven regression files':sum(t['origin']=='01F' for t in tests)==7,'version': bool(re.search(r'^Version: (?:0\.3\.0\.9008|0\.3\.[12]|0\.3\.2\.900[1234]|0\.4\.0(?:\.900[1234])?|0\.5\.0(?:\.900[1234])?|0\.6\.0(?:\.900[1234])?|0\.7\.0(?:\.900[12])?)$', (root/'DESCRIPTION').read_text(), re.M)),'README runtime status explicit':'NOT RUN' in (root/'README.md').read_text(),'CI fails on errors/warnings':'error-on: \'"warning"\'' in (root/'.github/workflows/R-CMD-check.yaml').read_text(),'release pipeline exit status':'quit(save = "no", status = status)' in (root/'tools/validate_release.R').read_text()}
for r in rows:
    if r['signature_status'] not in ['MATCH','REEXPORT'] or not r['rd_value']: print('REVIEW',r['function'],r['signature_status'],r['rd_value'],r['formals'],r['rd_usage'])
for k,v in checks.items():print(('PASS' if v else 'FAIL'),k)
summary={'exports':len(rows),'signature_status':dict(Counter(r['signature_status'] for r in rows)),'missing_rd_value':[r['function'] for r in rows if not r['rd_value']],'test_files':len(tests),'test_blocks':sum(t['test_that_blocks'] for t in tests),'regression_blocks':sum(t['test_that_blocks'] for t in tests if t['origin']=='01F'),'less_than_three_uncommented_mentions':[r['function'] for r in rows if r['rd_uncommented_mentions']<3],'checks':checks,'runtime':'NOT RUN'}
if out:(out/'01F8_integrated_summary.json').write_text(json.dumps(summary,indent=2)+'\n')
print(json.dumps(summary,indent=2));sys.exit(0 if all(checks.values()) else 1)
