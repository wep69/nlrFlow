"""15K: authenticated snapshot, build/check in new output, conservative check-log classification."""
import argparse, hashlib, json, os, platform, re, shutil, subprocess, sys, tarfile
from pathlib import Path
from audit_source import inspect, inventory, sha

def write(p,obj):
    p.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')

def classify(log):
    if not log.is_file(): return 'MISSING_LOG'
    lines=log.read_text(encoding='utf-8',errors='replace').splitlines()
    # 16M-06: anchor at column zero; the CRAN URL audit prints indented
    # 'Status: 200' lines that must not be confused with the final status.
    statuses=[x[8:].strip() for x in lines if x.startswith('Status: ')]
    if len(statuses)!=1: return 'INCOMPLETE_LOG'
    if statuses[0]=='OK':
        return 'CONFLICTING_LOG' if any(re.search(r'\b(?:WARNING|ERROR|NOTE)\s*$',x) for x in lines if x.startswith('* checking')) else 'CLEAN'
    if re.fullmatch(r'\d+ (?:ERRORS?|WARNINGS?|NOTES?)(?:, \d+ (?:ERRORS?|WARNINGS?|NOTES?))*',statuses[0],flags=re.I): return 'FINDINGS'
    return 'UNKNOWN_STATUS'

def execute(cmd,cwd,env,log,timeout):
    try:
        with log.open('xb') as f:
            r=subprocess.run(list(map(str,cmd)),cwd=cwd,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=timeout)
        return r.returncode
    except (OSError,subprocess.TimeoutExpired) as e:
        with log.open('ab') as f:f.write(('\n'+str(e)).encode())
        return -1

def run(a):
    out=Path(a.output).resolve();out.mkdir(parents=True,exist_ok=False)
    records=[]; status='BLOCKED'; env=dict(os.environ)
    env.update(OMP_NUM_THREADS='1',OPENBLAS_NUM_THREADS='1',MKL_NUM_THREADS='1',R_KEEP_PKG_SOURCE='yes',_R_CHECK_FORCE_SUGGESTS_='true' if a.profile=='full' else 'false')
    r=shutil.which(a.r);rs=shutil.which(a.rscript)
    try:
        if not a.source or not a.version or not re.fullmatch('[0-9a-fA-F]{64}',a.sha256 or ''):raise ValueError('Source, expected version and recorded SHA-256 required')
        if a.profile not in ('full','diagnostic'):raise ValueError('Invalid profile')
        src=Path(a.source).resolve(); copy=out/'input.tar.gz';shutil.copyfile(src,copy)
        info=inspect(copy,a.version,a.sha256);write(out/'source_inventory.json',info)
        records.append({'step':'identity','status':'PASS_STATIC','sha256':sha(copy),'version':a.version})
        extract=out/'source';extract.mkdir()
        with tarfile.open(copy,'r:*') as t:t.extractall(extract,filter='data')
        ds=sorted(extract.rglob('DESCRIPTION'),key=lambda p:len(p.parts));p=ds[0].parent
        files,_=inventory(p)
        if files!=info['files']:raise ValueError('Extracted inventory mismatch')
        if a.preflight:status='PREFLIGHT_ONLY';return 0
        if not a.reviewed:raise ValueError('Reviewed source required before executing code')
        if not r or not rs:raise ValueError('R and Rscript not found')
        if a.ci_env and a.dependency_library:raise ValueError('Choose one library mode')
        if not a.ci_env:
            if not a.dependency_library:raise ValueError('Dedicated library required')
            lib=Path(a.dependency_library).resolve()
            if not lib.is_dir() or (lib/'nlrFlow').exists() or out.is_relative_to(lib):raise ValueError('Invalid dedicated dependency library')
            if any(x.is_symlink() for x in lib.rglob('*')):raise ValueError('Review symlinks in dedicated library')
            site=out/'empty_site';site.mkdir();dest=out/'deps';shutil.copytree(lib,dest)
            env.update(R_LIBS='',R_LIBS_USER=str(dest),R_LIBS_SITE=str(site))
        # The CI library is provisioned by setup-r-dependencies; it is not a sandbox.
        for exe,label in [(r,'R_version'),(rs,'Rscript_version')]:
            rc=execute([exe,'--version'],out,env,out/(label+'.log'),a.timeout)
            if rc:raise ValueError(label+' failed')
        rc=execute([rs,'--vanilla','-e','print(sessionInfo()); print(.libPaths()); print(installed.packages()[,c("Package","Version","LibPath"),drop=FALSE])'],out,env,out/'R_environment.log',a.timeout)
        if rc:raise ValueError('Environment probe failed')
        build=out/'build';build.mkdir(); args=[r,'CMD','build']
        if a.profile=='diagnostic':args+=['--no-build-vignettes','--no-manual']
        rc=execute(args+[p],build,env,out/'build.log',a.timeout)
        artifacts=list(build.glob('*.tar.gz')); records.append(dict(step='build',returncode=rc,artifacts=[x.name for x in artifacts]))
        if rc or len(artifacts)!=1:raise ValueError('Build failed or expected unique tarball absent')
        built=artifacts[0]; bi=inspect(built,a.version);write(out/'built_inventory.json',bi)
        check=out/'check';check.mkdir(); args=[r,'CMD','check','--as-cran'] if a.profile=='full' else [r,'CMD','check','--no-manual','--ignore-vignettes']
        rc=execute(args+[built],check,env,out/'check.log',a.timeout)
        classification=classify(check/'nlrFlow.Rcheck'/'00check.log');records.append(dict(step='check',returncode=rc,classification=classification,built_sha256=sha(built)))
        if rc or classification!='CLEAN':status='CHECK_FINDINGS_OR_FAILURE';return 2
        status='CLEAN_CHECK_ONLY' if a.profile=='full' else 'DIAGNOSTIC_ONLY';return 0
    except (ValueError,OSError,tarfile.TarError) as e:
        records.append(dict(step='blocked',detail=str(e)));return 2
    finally:
        write(out/'summary.json',dict(status=status,profile=a.profile,source_version=a.version,platform=platform.platform(),python=sys.version,R=r,Rscript=rs,records=records,release_authorized=False,native_scientific_certified=False,identity_scope='matched supplied digest; provenance requires independent review'))

def main():
    p=argparse.ArgumentParser();p.add_argument('--source',type=Path);p.add_argument('--version');p.add_argument('--sha256');p.add_argument('--output',required=True,type=Path);p.add_argument('--profile',choices=['full','diagnostic'],default='full');p.add_argument('--preflight',action='store_true');p.add_argument('--reviewed',action='store_true');p.add_argument('--ci-env',action='store_true');p.add_argument('--dependency-library',type=Path);p.add_argument('--r',default='R');p.add_argument('--rscript',default='Rscript');p.add_argument('--timeout',type=int,default=3600);a=p.parse_args()
    if a.timeout<=0:p.error('positive timeout required')
    return run(a)
if __name__=='__main__':sys.exit(main())
