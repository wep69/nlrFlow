"""Read-only audit of an R source snapshot. No archive extraction or code execution."""
import argparse,csv,hashlib,json,re,sys,tarfile,zipfile
from pathlib import Path,PurePosixPath
from collections import Counter
MAX_FILES=50000
MAX_TOTAL=1024**3
MAX_TEXT=8*1024**2

def sha(p):
    with open(p,'rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()

def clean(name):
    if '\\' in name or name.startswith('/') or ':' in name: raise ValueError('Unsafe path: '+name)
    parts=PurePosixPath(name).parts
    if not parts or '..' in parts or any(x.rstrip(' .')!=x or not x for x in parts): raise ValueError('Unsafe path: '+name)
    if any(re.fullmatch(r'(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\..*)?',x,re.I) for x in parts): raise ValueError('Reserved Windows path: '+name)
    return '/'.join(parts)

def inventory(path):
    path=Path(path); entries={}; texts={}; seen=set(); nodes={}; total=0; members=0
    def add(name,size,kind,reader=None):
        nonlocal total,members
        name=clean(name); key=name.casefold(); members+=1
        if members>MAX_FILES or key in seen: raise ValueError('Duplicate path or excessive archive members: '+name)
        seen.add(key); nodes[key]=kind
        if kind=='dir': return
        total+=size
        if total>MAX_TOTAL or size<0: raise ValueError('Archive exceeds size limit')
        with reader() as f:
            h=hashlib.sha256(); n=0; chunks=[]
            wanted=(PurePosixPath(name).name in ('DESCRIPTION','NAMESPACE') or name.lower().endswith('.rd')) and size<=MAX_TEXT
            while b:=f.read(1024*1024):
                n+=len(b)
                if n>size: raise ValueError('Incorrect member length')
                h.update(b)
                if wanted: chunks.append(b)
            if n!=size: raise ValueError('Incorrect member length')
        entries[name]={'path':name,'bytes':size,'sha256':h.hexdigest()}
        if wanted: texts[name]=b''.join(chunks).decode('utf-8',errors='replace')
    if path.is_dir():
        if path.is_symlink(): raise ValueError('Symlink root')
        for p in sorted(path.rglob('*')):
            if p.is_symlink() or not (p.is_file() or p.is_dir()): raise ValueError('Unsupported file: '+str(p))
            add(p.relative_to(path).as_posix(),p.stat().st_size,'dir' if p.is_dir() else 'file',lambda p=p:p.open('rb'))
    else:
        with tarfile.open(path,'r:*') as t:
            for m in t:
                if not (m.isdir() or m.isfile()): raise ValueError('Unsupported tar member: '+m.name)
                add(m.name,m.size,'dir' if m.isdir() else 'file',lambda m=m:t.extractfile(m))
    for k in nodes:
        parts=k.split('/')
        if any(nodes.get('/'.join(parts[:i]))=='file' for i in range(1,len(parts))): raise ValueError('File/directory collision')
    # Choose package root from the shallowest DESCRIPTION; nested package-like folders are not used.
    roots=[x for x in entries if PurePosixPath(x).name=='DESCRIPTION']
    if not roots: raise ValueError('DESCRIPTION absent')
    depth=min(x.count('/') for x in roots); roots=[x for x in roots if x.count('/')==depth]
    if len(roots)!=1: raise ValueError('Ambiguous package root')
    prefix=roots[0][:-len('DESCRIPTION')]
    if any(not x.startswith(prefix) for x in entries): raise ValueError('Files outside package root')
    return {x[len(prefix):]:dict(v,path=x[len(prefix):]) for x,v in entries.items()}, {x[len(prefix):]:v for x,v in texts.items()}

def dcf(s):
    out={}; field=None
    for line in s.splitlines():
        if not line.strip():
            if out: break
            continue
        if line[0].isspace():
            if not field: raise ValueError('Invalid DESCRIPTION continuation')
            out[field]+=' '+line.strip(); continue
        m=re.fullmatch(r'([A-Za-z][A-Za-z0-9_@./-]*):\s*(.*)',line)
        if not m or m[1] in out: raise ValueError('Invalid or duplicate DESCRIPTION field')
        field=m[1];out[field]=m[2]
    return out

def namespace(s):
    # Only uncomplicated standalone export() calls. Full R parsing is required separately.
    exports=[]; other=[]
    for i,line in enumerate(s.splitlines(),1):
        line=line.strip()
        if not line or line.startswith('#'): continue
        m=re.fullmatch(r'export\(([^()]*)\)\s*(?:#.*)?',line)
        if not m: other.append({'line':i,'directive':line});continue
        vals=[x.strip().strip('"\'') for x in m[1].split(',')]
        if all(re.fullmatch(r'[A-Za-z.][A-Za-z0-9._]*',x) for x in vals): exports.extend(vals)
        else: other.append({'line':i,'directive':line})
    return sorted(set(exports)),other

def inspect(path,expected,expected_hash=None):
    path=Path(path); digest=sha(path) if path.is_file() else None
    if expected_hash and (not digest or digest.lower()!=expected_hash.lower()): raise ValueError('Source archive SHA-256 mismatch')
    files,text=inventory(path); meta=dcf(text.get('DESCRIPTION',''))
    if meta.get('Package')!='nlrFlow' or meta.get('Version')!=expected: raise ValueError('Unexpected package identity/version: '+str((meta.get('Package'),meta.get('Version'))))
    missing=[x for x in ['NAMESPACE','DESCRIPTION'] if x not in files]
    if not any(x.startswith('R/') and x.lower().endswith('.r') for x in files): missing.append('R/*.R')
    if missing: raise ValueError('Required source components absent: '+', '.join(missing))
    exports,other=namespace(text.get('NAMESPACE',''))
    aliases={}
    for name,body in text.items():
        if name.startswith('man/') and name.endswith('.Rd'):
            for a in re.findall(r'(?m)^\s*\\alias\{([^{}\n]+)\}',body): aliases.setdefault(a,[]).append(name)
    groups=Counter(x.split('/')[0] if '/' in x else '(root)' for x in files)
    counts={'files':len(files),'R_sources':sum(x.startswith('R/') and x.lower().endswith('.r') for x in files),'Rd_files':sum(x.startswith('man/') and x.endswith('.Rd') for x in files),'vignette_sources':sum(x.startswith('vignettes/') and x.lower().endswith(('.rmd','.qmd','.rnw','.rtex')) for x in files),'test_R_files':sum(x.startswith('tests/') and x.lower().endswith('.r') for x in files),'simple_explicit_exports':len(exports)}
    flags=[]
    for f in ['Title','Description','License']:
        if not meta.get(f): flags.append('Missing DESCRIPTION field '+f)
    if not (meta.get('Authors@R') or (meta.get('Author') and meta.get('Maintainer'))): flags.append('Review author/maintainer metadata')
    if not counts['test_R_files']: flags.append('No R test file found')
    if not counts['Rd_files']: flags.append('No Rd files found')
    if not counts['vignette_sources']: flags.append('No vignette source found')
    return {'package':'nlrFlow','version':expected,'archive_sha256':digest,'original_hash_matched':bool(expected_hash),'status':'STATIC_INVENTORY_ONLY','description':meta,'counts':counts,'groups':dict(groups),'exports':exports,'other_namespace_lines':other,'aliases':aliases,'explicit_exports_without_simple_rd_alias':sorted(set(exports)-set(aliases)),'review_flags':flags,'files':files}

def compare(a,b):
    A=a['files'];B=b['files']; rows=[]
    for x in sorted(set(A)|set(B)):
        change='ADDED' if x not in A else 'REMOVED' if x not in B else 'CHANGED' if A[x]['sha256']!=B[x]['sha256'] else 'UNCHANGED'
        rows.append({'path':x,'change':change,'before':A.get(x,{}).get('sha256',''),'after':B.get(x,{}).get('sha256','')})
    return rows,{'removed_simple_exports':sorted(set(a['exports'])-set(b['exports'])),'added_simple_exports':sorted(set(b['exports'])-set(a['exports'])),'status':'REVIEW_REQUIRED'}

def writecsv(p,rows,fields):
    with p.open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=fields);w.writeheader();w.writerows(rows)

def main():
    p=argparse.ArgumentParser();p.add_argument('--source',required=True);p.add_argument('--version',default='0.12.0.9024');p.add_argument('--expected-sha256');p.add_argument('--candidate');p.add_argument('--candidate-version');p.add_argument('--output',required=True);a=p.parse_args()
    if a.expected_sha256 and not re.fullmatch('[0-9a-fA-F]{64}',a.expected_sha256): p.error('Invalid SHA-256')
    if bool(a.candidate)!=bool(a.candidate_version): p.error('Supply both candidate and candidate-version')
    out=Path(a.output).resolve()
    for s in [a.source,a.candidate]:
        if s and Path(s).is_dir() and out.is_relative_to(Path(s).resolve()): p.error('Output must be outside source trees')
    if out.exists(): p.error('Output already exists')
    try:
        base=inspect(a.source,a.version,a.expected_sha256); cand=inspect(a.candidate,a.candidate_version) if a.candidate else None
        out.mkdir(parents=True)
        for label,data in [('baseline',base),('candidate',cand)]:
            if data is None: continue
            (out/(label+'.json')).write_text(json.dumps({k:v for k,v in data.items() if k!='files'},indent=2,ensure_ascii=False),encoding='utf-8')
            writecsv(out/(label+'_manifest.csv'),sorted(data['files'].values(),key=lambda r:r['path']),['path','bytes','sha256'])
        if cand:
            rows,api=compare(base,cand);writecsv(out/'file_diff.csv',rows,['path','change','before','after']);(out/'api_diff_static.json').write_text(json.dumps(api,indent=2),encoding='utf-8')
        print('Static inventory generated. Native validation and manual review remain required.')
    except (OSError,ValueError,tarfile.TarError) as e:
        print('BLOCKED:',e,file=sys.stderr);return 2
    return 0
if __name__=='__main__': sys.exit(main())
