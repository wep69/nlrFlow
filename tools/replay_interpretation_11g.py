"""Re-run 11A–11E independent Python references in isolation, retaining audit evidence.
Never executes R or Julia; 11F is a reporting-only phase.
"""
from pathlib import Path
import csv, hashlib, subprocess, sys, tempfile, shutil, platform
import numpy, scipy

P = Path(__file__).resolve().parents[1]

def main():
    # Optional output folder; default is outside the source tree.
    dest = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(tempfile.mkdtemp(prefix='nlrflow-11g-evidence-'))
    dest.mkdir(parents=True, exist_ok=True)
    results=[]
    with tempfile.TemporaryDirectory(prefix='nlrflow-11g-scratch-') as tmp:
        q=Path(tmp)
        shutil.copytree(P/'tools',q/'tools')
        shutil.copytree(P/'inst'/'metadata',q/'inst'/'metadata')
        for letter in 'ABCDE':
            phase='11'+letter
            rel=Path('inst/metadata')/('validation_'+phase)/(phase+'_reference_checks.csv')
            ref=P/rel; new=q/rel
            new.unlink()
            run=subprocess.run([sys.executable,str(q/'tools'/f'reference_{phase.lower()}.py')],capture_output=True,text=True)
            (dest/f'{phase}_replay.log').write_text(run.stdout+run.stderr,encoding='utf-8')
            if run.returncode != 0 or not new.is_file():
                raise RuntimeError(f'{phase} failed; inspect {dest}')
            with new.open() as f: actual=list(csv.DictReader(f))
            with ref.open() as f: expected=list(csv.DictReader(f))
            # Compare check identities, not platform-sensitive floating point strings.
            keys=[k for k in actual[0] if k not in ('actual','expected','status')] if actual else []
            assert actual and len(actual)==len(expected) and all(a['status']=='PASS' for a in actual)
            assert [[a[k] for k in keys] for a in actual]==[[a[k] for k in keys] for a in expected], phase
            copy=dest/f'{phase}_replay_checks.csv'; shutil.copyfile(new,copy)
            results.append((phase,len(actual),sum(a['status']=='PASS' for a in actual),run.returncode,hashlib.sha256(copy.read_bytes()).hexdigest(),'NOT RUN','NOT RUN'))
            print(f'{phase}: {len(actual)}/{len(actual)} PASS',flush=True)
    with (dest/'11G_reference_replay.csv').open('w',newline='') as f:
        w=csv.writer(f); w.writerow(['subphase','checks','passed','exit_code','check_csv_sha256','native_R','native_Julia']); w.writerows(results)
    (dest/'11G_python_environment.txt').write_text(f'Python {platform.python_version()}\nNumPy {numpy.__version__}\nSciPy {scipy.__version__}\nPlatform {platform.platform()}\nNative R and Julia NOT RUN.\n')
    print(f'{sum(a[2] for a in results)}/{sum(a[1] for a in results)} independent checks; evidence: {dest}')
if __name__=='__main__': main()
