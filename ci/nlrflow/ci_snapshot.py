"""Create exact git HEAD snapshot in disposable CI, not historical authentication."""
import sys, subprocess
from pathlib import Path
from audit_source import inventory,dcf,sha
if __name__=='__main__':
    out=Path(sys.argv[1]).resolve();out.mkdir(parents=True,exist_ok=False)
    (out/'commit.txt').write_bytes(subprocess.check_output(['git','rev-parse','HEAD']))
    src=out/'candidate.tar.gz'
    subprocess.run(['git','archive','--format=tar.gz','--prefix=nlrFlow/','-o',str(src),'HEAD'],check=True)
    _,t=inventory(src);meta=dcf(t['DESCRIPTION'])
    if meta.get('Package')!='nlrFlow':raise ValueError('Not nlrFlow')
    subprocess.run([sys.executable,str(Path(__file__).with_name('run_check.py')),'--source',str(src),'--version',meta['Version'],'--sha256',sha(src),'--output',str(out/'validation'),'--ci-env','--reviewed'],check=True)
