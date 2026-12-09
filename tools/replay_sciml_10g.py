"""Re-execute independent references in a scratch directory, leaving source intact."""
import csv, pathlib, shutil, subprocess, sys, tempfile
P=pathlib.Path(__file__).resolve().parents[1]
SCRIPTS=['ode_10a','ode_10b','neural_10c','pinn_10d','symbolic_10e','dynamic_10f']
def main():
    with tempfile.TemporaryDirectory(prefix='nlrflow-replay-') as tmp:
        q=pathlib.Path(tmp); shutil.copytree(P/'tools',q/'tools'); shutil.copytree(P/'inst'/'metadata',q/'inst'/'metadata')
        total=0
        for phase,script in zip('ABCDEF',SCRIPTS):
            folder=q/'inst'/'metadata'/f'validation_10{phase}'
            f=folder/f'10{phase}_checks.csv'; f.unlink()
            subprocess.run([sys.executable,str(q/'tools'/f'reference_{script}.py')],check=True)
            rows=list(csv.DictReader(f.open())); old=list(csv.DictReader((P/'inst'/'metadata'/f'validation_10{phase}'/f'10{phase}_checks.csv').open()))
            assert rows and len(rows)==len(old) and all(r['status']=='PASS' for r in rows),phase
            total+=len(rows); print(f'10{phase}: {len(rows)}/{len(rows)} PASS')
        print(f'{total}/{total} independent reference checks. Native R/Julia NOT RUN by this script.')
if __name__=='__main__': main()
