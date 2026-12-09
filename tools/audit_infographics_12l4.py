"""Structural and teaching-reference checks; no nlrFlow estimator execution."""
from pathlib import Path
from collections import Counter
import csv,math,re,sys,xml.etree.ElementTree as ET,hashlib
from itertools import combinations,permutations
import numpy as np
from scipy.integrate import quad
from scipy.stats import norm
ROOT=Path(__file__).resolve().parents[1]; META=ROOT/'inst/metadata/editorial_12L_4'; META.mkdir(exist_ok=True)
rows=list(csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open()))[20:30]; ns={'s':'http://www.w3.org/2000/svg'}; checks=[]
def check(g,n,v):checks.append((g,n,'PASS' if bool(v) else 'FAIL'))
def close(g,n,x,y,rtol=1e-8):check(g,n,np.allclose(x,y,rtol=rtol,atol=1e-9))
for row in rows:
 g=ET.parse(ROOT/'inst/infographics'/f"{row['asset_stem']}.svg").getroot();v=g.attrib['viewBox'].split();txt=' '.join(g.itertext());id=row['id']
 check('SVG',id+' ratio 3:2',math.isclose(float(v[2])/float(v[3]),1.5))
 check('SVG',id+' vector paths and no raster',g.find('.//s:path',ns) is not None and g.find('.//s:image',ns) is None)
 check('SVG',id+' title and accessible description',g.find('s:title',ns).text==row['title_en'] and g.find('s:desc',ns).text==row['alt_text'])
 check('SVG',id+' text and footer',len(g.findall('.//s:text',ns))>5 and f'nlrFlow | {id} | Conceptual illustration' in txt)
 check('SVG',id+' no scripts or external href',g.find('.//s:script',ns) is None and not any(v.startswith(('http:','https:','file:')) for e in g.iter() for k,v in e.attrib.items() if k.endswith('href')))
check('STATIC','30 distinct SVG files',len(list((ROOT/'inst/infographics').glob('F*.svg')))==30)
check('STATIC','100 exports',len(re.findall(r'^export\(', (ROOT/'NAMESPACE').read_text(),re.M))==100)
check('STATIC','48 vignettes',len(list((ROOT/'vignettes').glob('*.Rmd')))==48)
check('STATIC','124 Rd files',len(list((ROOT/'man').glob('*.Rd')))==124)
check('STATIC','all mapped source files exist',all((ROOT/p).is_file() for row in rows for p in row['vignette_files'].split(';')))
for r in csv.DictReader((ROOT/'inst/metadata/editorial_12L_3/figure_manifest.csv').open()):
 check('STATIC',r['id']+' prior SVG unchanged',hashlib.sha256((ROOT/r['asset_path']).read_bytes()).hexdigest()==r['sha256'])
# F21: independent normal-normal teaching reference for prior and posterior prediction, not displayed as a fit.
prior_var=4.;noise_var=1.;y=2.;post_var=1/(1/prior_var+1/noise_var);post_mean=post_var*y/noise_var
marg=quad(lambda th:norm.pdf(th,scale=2)*norm.pdf(y,loc=th),-30,30)[0]
close('F21','prior predictive density',marg,norm.pdf(y,scale=np.sqrt(5)))
for theta in [-1,0,1,2,3]:close('F21',f'Bayes identity theta={theta}',norm.pdf(theta,scale=2)*norm.pdf(y,loc=theta)/marg,norm.pdf(theta,loc=post_mean,scale=np.sqrt(post_var)))
check('F21','prior and posterior predictive variances differ',prior_var+noise_var>post_var+noise_var)
# F22: plotted traces are illustrations, not sampler results.
t=np.arange(85);a=.15*(np.sin(t*1.7)+.45*np.sin(t*.79));b=.15*np.sin(t*2.13+.8)
check('F22','mixing sketch ranges overlap',a.min()<b.max() and b.min()<a.max());check('F22','separated sketch ranges disjoint',(a-.55).max()<(b+.55).min());check('F22','equal trace lengths',len(a)==len(b)==85)
# F23: exact rank uniformity by permutations of exchangeable continuous draws (no simulation results claimed).
for m in [1,2,3,4,5]:
 ranks=Counter(p.index(0) for p in permutations(range(m+1)));check('F23',f'exchangeable rank support M={m}',set(ranks)==set(range(m+1)));check('F23',f'equal rank probabilities M={m}',len(set(ranks.values()))==1)
# F24: exact importance identity on discrete posterior draws. No PSIS computed.
for probs,lik in [(np.array([.2,.3,.5]),np.array([.1,.4,.8])),(np.array([.4,.6]),np.array([.8,.2]))]:
 full=probs*lik/(probs@lik);weights=full/lik;weights/=weights.sum();close('F24','raw LOO weights recover prior in one-observation case',weights,probs);close('F24','held-out predictive harmonic identity',1/np.sum(full/lik),probs@lik)
# F25: actual schematic partitions.
row_test=set(np.random.default_rng(125).choice(30,8,replace=False));r=np.array([[(j*6+k) not in row_test for k in range(6)] for j in range(5)]);g=np.array([[j not in [1,4]]*6 for j in range(5)]);t=np.array([[k<4 for k in range(6)]]*5)
for name,a in [('row',r),('group',g),('time',t)]:check('F25',name+' partition nonempty and disjoint',a.any() and (~a).any() and not np.any(a & ~a))
check('F25','group split intact',np.all(g.all(1)|(~g).all(1)));check('F25','future strictly after train',np.where(t)[1].max()<np.where(~t)[1].min());close('F25','independent row test count',(~r).sum(),8)
# F26: rank rule and group scoring target, hypothetical arrays only.
for n,alpha,k in [(4,.1,5),(9,.1,9),(19,.05,19),(3,.2,4)]:close('F26',f'order statistic n={n} alpha={alpha}',math.ceil((n+1)*(1-alpha)),k);check('F26',f'unbounded iff k>n: {n}',(k>n)==(k==n+1))
scores=np.array([[.2,.4,.9,.1],[.1,.3,.5,.8],[.2,.9,.4,.3]])
close('F26','max score index matches illustration',scores.argmax(axis=1),[2,3,1]);check('F26','max score dominates every row',np.all(scores<=scores.max(axis=1)[:,None]));check('F26','uniform row probabilities sum to one',math.isclose(sum([.25]*4),1))
# F27: exact weighted candidate curves and convexity.
x=np.linspace(0,5,240);curves=np.array([1-np.exp(-x),x/(1+x),1-np.exp(-.5*x)]);w=np.array([.4,.35,.25]);m=w@curves
close('F27','weights sum one',w.sum(),1);check('F27','nonnegative weights',np.all(w>=0));close('F27','weighted sum by scalar loop',m,[sum(w[j]*c for j,c in enumerate(col)) for col in curves.T]);check('F27','mixture bounded by candidate envelope',np.all(m>=curves.min(0)-1e-12) and np.all(m<=curves.max(0)+1e-12))
# F28: verify sensitivities independently by finite differences and local quadratic form.
f=lambda t,A,k:A*(1-np.exp(-k*t));t=np.linspace(.01,.45,120);s1=lambda t:1-np.exp(-t);s2=lambda t:t*np.exp(-t);h=1e-5
for name,analytic,fd in [('A',s1(t),(f(t,1+h,1)-f(t,1-h,1))/(2*h)),('k',s2(t),(f(t,1,1+h)-f(t,1,1-h))/(2*h))]:close('F28',name+' analytic sensitivity',analytic,fd)
J=np.column_stack([s1(t),s2(t)]);I=J.T@J
check('F28','near collinearity',np.corrcoef(J.T)[0,1]>.98);check('F28','positive definite but poorly conditioned',np.linalg.eigvalsh(I)[0]>0 and np.linalg.cond(I)>100)
for d in [[.1,-.2],[.5,.3],[-.2,.2]]:close('F28','quadratic loss identity',np.array(d)@I@np.array(d),np.sum((J@d)**2))
new=np.vstack([J,[s1(3),s2(3)]]);check('F28','new measurement improves minimum information eigenvalue',np.linalg.eigvalsh(new.T@new)[0]>np.linalg.eigvalsh(I)[0])
# F29: each actual displayed trajectory changes one input per step.
for xy in [[(.1,.1),(.45,.1),(.45,.45)],[(.85,.8),(.5,.8),(.5,.45)],[(.2,.8),(.2,.45),(.55,.45)]]:check('F29','Morris one-coordinate step',np.all(np.count_nonzero(np.abs(np.diff(xy,axis=0))>1e-10,axis=1)==1))
# Independent uniform inputs, f=x+y+xy: exact ANOVA components from centering.
v1=(1.5**2)/12;v2=v1;v12=1/144;v=v1+v2+v12
close('F29','variance decomposition sum',2*v1/v+v12/v,1);check('F29','total index >= first order',(v1+v12)/v>=v1/v);close('F29','analytic variance by double integration',quad(lambda x:quad(lambda y:(x+y+x*y-1.25)**2,0,1)[0],0,1)[0],v)
# F30: score by det via independent 2x2 Cauchy-Binet sum of squared minors.
t=np.array([.25,.5,1,1.5,2,3,4,5]);J=np.column_stack([s1(t),s2(t)]);score=lambda ids:np.linalg.det(J[list(ids)].T@J[list(ids)]);ref=lambda ids:sum((J[i,0]*J[j,1]-J[j,0]*J[i,1])**2 for i,j in combinations(ids,2))
pair=max(combinations(range(len(t)),2),key=score);third=max((i for i in range(len(t)) if i not in pair),key=lambda i:score((*pair,i)));selected=(*pair,third)
for ids in [pair,selected,*[(*pair,i) for i in range(len(t)) if i not in pair]]:close('F30','determinant by minors '+str(ids),score(ids),ref(ids))
check('F30','selected distinct and on grid',len(set(selected))==3 and all(0<=i<len(t) for i in selected));check('F30','greedy gain positive',score(selected)>score(pair));check('F30','best pair matches independent score',pair==max(combinations(range(len(t)),2),key=ref));check('F30','greedy extension matches independent score',third==max((i for i in range(len(t)) if i not in pair),key=lambda i:ref((*pair,i))))
with (META/'reference_and_static_checks.csv').open('w',newline='') as f:w=csv.writer(f);w.writerow(['group','check','status']);w.writerows(checks)
print(Counter(('STRUCTURE' if g in ('SVG','STATIC') else 'REFERENCE',s) for g,_,s in checks));print('TOTAL',sum(s=='PASS' for _,_,s in checks),'/',len(checks));print('FAILURES',[r for r in checks if r[-1]=='FAIL']);sys.exit(any(s=='FAIL' for _,_,s in checks))
