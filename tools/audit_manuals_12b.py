from pathlib import Path
import re,csv,sys
root=Path(__file__).resolve().parents[1]; R=root/'R'; M=root/'man'
# balanced expression scanner, respecting quotes, comments and escapes
# Rd extraction uses balanced braces and escaped characters; not full Rd parser.
def balanced(s,start,rd=False):
    op=s[start]; close={'(':')','{':'}','[':']'}[op]; depth=1; q=None; esc=False; comment=False
    for i in range(start+1,len(s)):
        c=s[i]
        if esc: esc=False; continue
        if c=='\\': esc=True; continue
        if not rd:
            if comment:
                if c=='\n':comment=False
                continue
            if q:
                if c==q:q=None
                continue
            if c in "'\"`":q=c;continue
            if c=='#':comment=True;continue
        if c==op:depth+=1
        elif c==close:
            depth-=1
            if not depth:return s[start+1:i],i+1
    raise ValueError('unbalanced '+s[start:start+70])
def tag(s,t):
    m=re.search(r'\\'+t+r'\{',s)
    return balanced(s,m.end()-1,True)[0] if m else ''
def norm(s):
    from decimal import Decimal
    toks=re.findall(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|`[^`]*`|(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?L?|[A-Za-z_.][A-Za-z0-9_.]*|[^\s]',s)
    # Handle a decimal starting with a dot, captured by the identifier branch.
    return ''.join(str(Decimal(t).normalize()) if re.fullmatch(r'(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?',t) else t for t in toks)
def formals(s):
    # comma separated at top level
    args=[]; buf=''; q=None; esc=False; d=0
    for c in s+',':
        if esc:buf+=c;esc=False;continue
        if q:
            buf+=c
            if c=='\\':esc=True
            elif c==q:q=None
            continue
        if c in "'\"`":q=c;buf+=c;continue
        if c in '([{':d+=1
        if c in ')]}':d-=1
        if c==',' and d==0:
            if buf.strip():args.append(buf.strip())
            buf='';continue
        buf+=c
    return args
sources={}
for p in R.glob('*.R'):
    s=p.read_text()
    for m in re.finditer(r'(?m)^(`[^`]+`|[.\w]+)\s*<-\s*function\s*\(',s):
        fn=m[1].strip('`'); sig,end=balanced(s,m.end()-1); lines=s[:m.start()].splitlines(); block=[]
        for l in reversed(lines):
            if l.startswith("#'"):block.append(l[2:].strip())
            else:break
        sources[fn]=(p,sig,'\n'.join(reversed(block)))
exports=[a.strip('"') for a in re.findall(r'export\(([^)]+)\)',(root/'NAMESPACE').read_text())]

# Lexical coverage of all Rd topics, public formals, and S3 methods.
from collections import Counter
out=Path(sys.argv[1]) if len(sys.argv)>1 else root/'inst/metadata/editorial_12B'
out.mkdir(parents=True,exist_ok=True)
def save(name,rows):
    with (out/name).open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
manuals={p.name:p.read_text() for p in sorted(M.glob('*.Rd'))}; aliases={}
for p,s in manuals.items():
    for a in re.findall(r'\\alias\{([^}]+)\}',s):aliases.setdefault(a.replace('\\%','%'),[]).append(p)
s3=[(a.strip('"'),b) for a,b in re.findall(r'(?m)^S3method\(([^,]+),([^)]*)\)',(root/'NAMESPACE').read_text())]
methods={a+'.'+b:(a,b) for a,b in s3}
# Every callable signature is matched against source; topic-level shared arguments allowed.
rows=[]; topics=[]; links=[]
for p,s in manuals.items():
    u=tag(s,'usage'); n=tag(s,'name').replace('\\%','%'); args=tag(s,'arguments'); items={i.strip() for j in re.findall(r'\\item\{([^}]+)\}\{',args) for i in j.split(',')}; calls=[]
    for a,files in aliases.items():
        if p not in files or a not in sources:continue
        if a in methods:
            meth,cls=methods[a]; pat=r'\\method\{'+re.escape(meth)+r'\}\{'+re.escape(cls)+r'\}\s*\('
        else:pat=r'(?<![\w.])'+re.escape(a)+r'\s*\('
        m=re.search(pat,u); src,sig,block=sources[a]; source_args=formals(sig); formal_names=[x.split('=',1)[0].strip() for x in source_args]
        rd_args=formals(balanced(u,m.end()-1)[0]) if m else []
        same=bool(m) and [norm(x) for x in source_args]==[norm(x) for x in rd_args]
        missing=set(formal_names)-items; calls.append(a)
        rows.append(dict(function=a,category='public' if a in exports else 'S3' if a in methods else 'internal',manual=p,source=src.name,source_formals='; '.join(source_args),Rd_formals='; '.join(rd_args),formals_match=same,missing_arguments=';'.join(sorted(missing)),value_present=bool(tag(s,'value')),source_return_tag=bool(re.search(r'@return\b',block)),native_status='NOT RUN'))
    # pipe is an imported alias, not a function definition in this package.
    if n=='%>%':
        rows.append(dict(function=n,category='public',manual=p,source='zzz.R (magrittr alias)',source_formals='imported operator',Rd_formals=u.strip(),formals_match='alias: not compared',missing_arguments=';'.join(sorted({'lhs','rhs'}-items)),value_present=bool(tag(s,'value')),source_return_tag='imported operator',native_status='NOT RUN'))
    unresolved=[]
    for m in re.finditer(r'\\link(?:\[([^]]+)\])?\{([^}]+)\}',s):
        qual,lab=m.groups(); target=qual[1:] if qual and qual.startswith('=') else lab if not qual else None
        state='external package: not verified' if target is None else 'local alias present' if target in aliases else 'unresolved local alias'
        links.append(dict(manual=p,target=target or qual,label=lab,status=state))
        if target and target not in aliases:unresolved.append(target)
    topics.append(dict(manual=p,topic=n,kind='public' if n in exports else 'S3' if any(a in methods for a in calls) else 'internal' if n.startswith('.') else 'package/datasets',description=bool(tag(s,'description')),title=bool(tag(s,'title')),value=bool(tag(s,'value')),details=bool(tag(s,'details')),usage=bool(u),callables=';'.join(calls),examples=bool(tag(s,'examples')),dontrun_markers=tag(s,'examples').count('\\dontrun'),unresolved_links=';'.join(unresolved),native_status='NOT RUN'))
save('callable_audit.csv',rows);save('rd_topic_audit.csv',topics);save('link_audit.csv',links)
checks={
 'all exports have unique aliases':all(len(aliases.get(a,[]))==1 for a in exports),
 'all registered S3 methods have unique aliases':all(len(aliases.get(a,[]))==1 for a in methods),
 'all local callable signatures match':all(r['formals_match'] is True for r in rows if r['function']!='%>%'),
 'all local formals documented':all(not r['missing_arguments'] for r in rows),
 'all callable topics have return value':all(r['value_present'] for r in rows),
 'all titles and descriptions present':all(r['title'] and r['description'] for r in topics),
 'no unresolved local explicit links':all(not r['unresolved_links'] for r in topics),
 'no duplicate aliases':all(len(v)==1 for v in aliases.values()),
 'all 100 exports covered':{r['function'] for r in rows if r['category']=='public'}==set(exports),
 'all 21 S3 methods covered':{r['function'] for r in rows if r['category']=='S3'}==set(methods),
}
summary=[f'Rd topics: {len(topics)}',f'Callable entries: {len(rows)}',f'Public: {len(exports)} (one imported pipe alias)',f'S3: {len(methods)}',f'Internal callable topics: {sum(r["category"]=="internal" for r in rows)}',f'Local signatures compared: {sum(r["function"]!="%>%" for r in rows)}',f'Explicit links: {len(links)}',f'Local links: {sum(r["status"]=="local alias present" for r in links)}',f'External links: {sum(r["status"].startswith("external") for r in links)}',f'Checks: {sum(checks.values())}/{len(checks)}']+[f'{"PASS" if v else "FAIL"}: {k}' for k,v in checks.items()]+['Native R parse, roxygen regeneration, example execution and scientific acceptance: NOT RUN']
(out/'manual_audit_summary.txt').write_text('\n'.join(summary)+'\n');print('\n'.join(summary))
if not all(checks.values()):
    for r in rows:
        if r['formals_match'] is False or r['missing_arguments'] or not r['value_present']:print(r)
    sys.exit(1)
