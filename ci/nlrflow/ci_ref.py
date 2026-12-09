"""Independent reference, not nlrFlow API. CI provisions dependencies beforehand."""
import subprocess,sys
from pathlib import Path
if __name__=='__main__':
    root=Path(__file__).resolve().parent/'reference'; engine=sys.argv[1];out=Path(sys.argv[2]).resolve();out.mkdir(parents=True,exist_ok=False)
    if engine=='R': cmd=['Rscript','--vanilla',str(root/'native/reference.R'),str(out/'actual')]
    elif engine=='Julia':
        project=Path(sys.argv[3]).resolve()
        for f in ('Project.toml','Manifest.toml'):
            if not (project/f).is_file():raise ValueError('Missing '+f)
            (out/f).write_bytes((project/f).read_bytes())
        cmd=['julia','--startup-file=no','--project='+str(project),str(root/'native/reference.jl'),str(out/'actual')]
    else:raise ValueError('Unknown engine')
    with (out/'run.log').open('wb') as f:subprocess.run(cmd,cwd=root,stdout=f,stderr=subprocess.STDOUT,check=True)
    subprocess.run([sys.executable,str(root/'compare_native.py'),str(out/'actual'),'--output',str(out/'comparison.csv')],check=True)
