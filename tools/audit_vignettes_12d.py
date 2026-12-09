#!/usr/bin/env python3
"""12D source inventory and independent data/identity checks; not a knitr run."""
import csv, re, math, hashlib, sys, json
from pathlib import Path
from collections import Counter, defaultdict
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]) if len(sys.argv)>1 else root/'inst/metadata/editorial_12D'
out.mkdir(parents=True,exist_ok=True)
def readcsv(p):
    with p.open(encoding='utf-8-sig',newline='') as f: return list(csv.DictReader(f))
def writecsv(name,rows):
    with (out/name).open('w',encoding='utf-8',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
base={r['file']:r for r in readcsv(root/'inst/metadata/editorial_12A/vignette_inventory.csv')}
rows=[]; checks=[]; chunks=[]
def check(label,ok):
    checks.append((label,bool(ok)))
for p in sorted((root/'vignettes').glob('v0[1-7]-*.Rmd')):
    s=p.read_text(encoding='utf-8'); body=s.split('---',2)[-1]
    prose=re.sub(r'(?ms)^```.*?^```[^\n]*','',body)
    # Editorial estimate: remove Markdown table lines; equations and headings may remain.
    prose=re.sub(r'(?m)^\|.*$','',prose)
    words=len(re.findall(r'\b[\w]+(?:[-’][\w]+)*\b',prose))
    found=re.findall(r'(?ms)^```\{r([^\n]*)\}\n(.*?)^```\s*$',body)
    names=[]
    for i,(header,code) in enumerate(found,1):
        label=header.strip().split(',')[0].strip()
        if label and '=' not in label:names.append(label)
        chunks.append(dict(file=p.name,chunk=i,label=label,eval_false=bool(re.search(r'eval\s*=\s*FALSE',header)),lines=len(code.splitlines()),runtime='NOT RUN'))
    check(p.name+': balanced fence count',len(re.findall(r'(?m)^```',body))==2*len(found))
    check(p.name+': unique explicit labels',len(names)==len(set(names)))
    check(p.name+': objectives, execution status and exercises',all(t in s for t in ['Learning objectives and prerequisites','Execution status','Exercise']) or all(t in s for t in ['Learning objectives and prerequisites','Execution status','Self-check']))
    rows.append(dict(file=p.name,baseline_12A_prose_words=base[p.name]['prose_words'],current_prose_words_approx=words,source_words=len(s.split()),r_chunks=len(found),disabled_chunks=sum(bool(re.search(r'eval\s*=\s*FALSE',a)) for a,b in found),editorial_target='4000-4800 (guide)',length_status='BELOW TARGET' if words<4000 else 'REVIEW',runtime='NOT RUN'))
check('seven assigned vignettes',len(rows)==7)
check('43 vignette sources preserved',len(list((root/'vignettes').glob('*.Rmd')))==43)
writecsv('vignette_revision_inventory.csv',rows);writecsv('chunk_inventory.csv',chunks)
# Independent checks against frozen teaching data.
spec=[('okra_growth_raw','day_after_flowering','fruit_length',530,10,None,None),('agronomy_growth','day','biomass_Mg_ha',96,8,['cultivar','block'],12),('soil_infiltration','time_min','cumulative_infiltration_mm',150,10,['management','block'],15),('soil_water_retention','pressure_head_kPa','water_content_cm3_cm3',135,9,['core_id'],15),('soil_p_sorption','solution_P_mg_L','sorbed_P_mg_kg',108,9,['sample_id'],12),('soil_fertility_p','P2O5_kg_ha','grain_yield_Mg_ha',84,7,None,None),('plant_physiology_light','PAR_umol_m2_s','A_umol_CO2_m2_s',162,9,['plant_id'],18)]
summary=[]
for name,x,y,n,nx,unit,nu in spec:
    d=readcsv(root/'inst/extdata'/f'{name}.csv'); xs=[float(r[x]) for r in d];ys=[float(r[y]) for r in d]
    units=len({tuple(r[k] for k in unit) for r in d}) if unit else None
    check(name+': row count and distinct predictor values',len(d)==n and len(set(xs))==nx)
    if unit:check(name+': teaching unit identifiers',units==nu)
    summary.append(dict(dataset=name,rows=len(d),predictor=x,x_min=min(xs),x_max=max(xs),distinct_x=len(set(xs)),response=y,y_min=min(ys),y_max=max(ys),unit_columns=';'.join(unit or []),unit_count=units if units is not None else '',origin='transcription; units/hierarchy unconfirmed' if name.startswith('okra') else 'frozen simulation'))
writecsv('dataset_reference_summary.csv',summary)
raw=readcsv(root/'inst/extdata/okra_growth_raw.csv'); means=readcsv(root/'inst/extdata/okra_growth_means.csv'); by=defaultdict(list)
for r in raw:by[float(r['day_after_flowering'])].append(float(r['fruit_length']))
check('okra: 53 records on every sampling day',set(map(len,by.values()))=={53})
check('okra: stored means and counts reproduced',all(abs(sum(by[float(r['day_after_flowering'])])/53-float(r['fruit_length']))<1e-9 and int(r['n'])==53 for r in means))
# Separate analytic references, not R estimates.
A,delta,k,price,cost=8,5,.03,300,15
opt=math.log(price*delta*k/cost)/k
grid=list(range(0,181,5)); margin=lambda x:price*(A-delta*math.exp(-k*x))-cost*x
best=max(grid,key=margin)
check('economic optimum: first-order condition',abs(price*delta*k*math.exp(-k*opt)-cost)<1e-10)
check('economic optimum: discrete solution within grid spacing',abs(best-opt)<=5)
Amax,alpha,Rd=20,.05,2
Ic=Rd*Amax/(alpha*(Amax-Rd)); net=lambda x:Amax*alpha*x/(Amax+alpha*x)-Rd
check('light compensation: net response zero',abs(net(Ic))<1e-10)
check('light: net asymptote',Amax-Rd==18)
writecsv('analytic_reference_values.csv',[dict(quantity='continuous economic dose',value=opt,unit='kg/ha',origin='hypothetical analytical reference'),dict(quantity='discrete economic dose',value=best,unit='kg/ha',origin='hypothetical grid reference'),dict(quantity='light compensation',value=Ic,unit='umol photons/m2/s',origin='hypothetical analytical reference'),dict(quantity='net assimilation asymptote',value=Amax-Rd,unit='umol CO2/m2/s',origin='hypothetical analytical reference')])
manifest=readcsv(root/'inst/metadata/dataset_manifest.csv');check('all 14 dataset hashes preserved',len(manifest)==14 and all(hashlib.sha256((root/'inst/extdata'/r['file']).read_bytes()).hexdigest()==r['sha256'] for r in manifest))
(out/'static_checks.txt').write_text('\n'.join(('PASS: ' if ok else 'FAIL: ')+n for n,ok in checks)+f'\n{sum(ok for n,ok in checks)}/{len(checks)} checks passed. Native R NOT RUN.\n',encoding='utf-8')
print((out/'static_checks.txt').read_text());print('Approximate prose words:',sum(int(r['current_prose_words_approx']) for r in rows)); print('Chunks:',len(chunks))
if not all(ok for _,ok in checks):sys.exit(1)
