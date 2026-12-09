"""Scientific teaching-reference and vector integrity audit. No R execution."""
from pathlib import Path
from collections import Counter
import csv,hashlib,math,xml.etree.ElementTree as ET,re,sys
import numpy as np
from scipy.integrate import quad
ROOT=Path(__file__).resolve().parents[1]
META=ROOT/'inst/metadata/editorial_12L_2';META.mkdir(exist_ok=True)
rows=list(csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open()))[:10]
ns={'s':'http://www.w3.org/2000/svg'};checks=[]
def check(group,name,ok):checks.append((group,name,'PASS' if bool(ok) else 'FAIL'))
def close(group,name,x,y,rtol=1e-8):check(group,name,np.allclose(x,y,rtol=rtol,atol=1e-9))
for r in rows:
 p=ROOT/'inst/infographics'/f"{r['asset_stem']}.svg";g=ET.parse(p).getroot();v=g.attrib['viewBox'].split();txt=' '.join(g.itertext());id=r['id'];
 check('SVG',id+' ratio 3:2',math.isclose(float(v[2])/float(v[3]),1.5))
 check('SVG',id+' native vector paths; no raster image',g.find('.//s:path',ns) is not None and g.find('.//s:image',ns) is None)
 check('SVG',id+' title and accessible description',g.find('s:title',ns).text==r['title_en'] and g.find('s:desc',ns).text==r['alt_text'])
 check('SVG',id+' editable text nodes and footer',len(g.findall('.//s:text',ns))>5 and f'nlrFlow | {id} |' in txt)
 check('SVG',id+' no external links or script',g.find('.//s:script',ns) is None and not any(v.startswith(('http:','https:','file:')) for e in g.iter() for k,v in e.attrib.items() if k.endswith('href')))
check('SVG','ten separate SVGs',len(list((ROOT/'inst/infographics').glob('F*.svg')))==10)
x=np.arange(6.);f=lambda b:b[0]+b[1]*x+b[2]*x*x;u=np.array([1,.5,.3]);v=np.array([2,.1,.6]);close('F02','quadratic coefficient superposition',f(u+v),f(u)+f(v))
g=lambda k:6*(1-np.exp(-k*x));check('F02','exponential not linear in k',not np.allclose(g(.7+.3),g(.7)+g(.3)))
roots=np.sort(np.roots([4,0,-4,.25]));a,b,c=roots;close('F03','stationary points',4*roots*(roots**2-1)+.25,0);check('F03','two minima and saddle along x',12*a*a-4>0 and 12*c*c-4>0 and 12*b*b-4<0);check('F03','left basin lower objective',(a*a-1)**2+.25*a<(c*c-1)**2+.25*c)
nu=2.;s=2.;ml=7.;mg=10.;mr=15.;fun=[lambda x:1/(1+np.exp(-(x-ml)/s)),lambda x:np.exp(-np.exp(-(x-mg)/s)),lambda x:(1+np.exp(-(x-mr)/s))**(-1/nu)];ti=[ml,mg,mr-s*np.log(nu)];half=[ml,mg-s*np.log(np.log(2)),mr-s*np.log(2**nu-1)];frac=[.5,1/np.e,(1+nu)**(-1/nu)]
for g,t,h,y,n in zip(fun,ti,half,frac,['logistic','Gompertz','Richards']):
 close('F04',n+' inflection fraction',g(t),y);close('F04',n+' half-response fraction',g(h),.5);check('F04',n+' second derivative near zero',abs((g(t+.001)-2*g(t)+g(t-.001))/.001**2)<1e-6);check('F04',n+' monotonicity',np.all(np.diff(g(np.linspace(0,20,101)))>0))
K=20;r=.3;m=14;p=lambda t:1/(1+np.exp(-r*(t-m)));g=lambda t:K*p(t);d=lambda t:K*r*p(t)*(1-p(t));dd=lambda t:K*r*r*p(t)*(1-p(t))*(1-2*p(t));close('F05','maximum growth',d(m),K*r/4);close('F05','zero acceleration',dd(m),0);check('F05','acceleration sign change',dd(m-2)>0>dd(m+2));close('F05','threshold crossing',g(m+np.log(15/(K-15))/r),15);close('F05','integrated rate',quad(d,0,30)[0],g(30)-g(0))
raw=list(csv.DictReader((ROOT/'inst/extdata/okra_growth_raw.csv').open()));means=list(csv.DictReader((ROOT/'inst/extdata/okra_growth_means.csv').open()));cnt=Counter(r['day_after_flowering'] for r in raw);check('F06','530 rows',len(raw)==530);check('F06','ten days',len(cnt)==10);check('F06','53 per day',set(cnt.values())=={53});check('F06','ten mean rows and counts',len(means)==10 and all(int(r['n'])==cnt[r['day_after_flowering']] for r in means));
for col in ['fruit_length','fruit_diameter']:
 close('F06',col+' mean rows agree with raw',[float(r[col]) for r in means],[np.mean([float(s[col]) for s in raw if s['day_after_flowering']==r['day_after_flowering']]) for r in means])
B=6;b1=2;b2=-b1/(2*B);close('F07','quadratic stationary knot',-b1/(2*b2),B);close('F07','quadratic derivative at join',b1+2*b2*B,0);check('F07','linear sharp join',8/B>0);check('F07','Mitscherlich below asymptote at finite doses',np.all(10-8*np.exp(-.35*np.linspace(0,12,101))<10))
rate=lambda t:.3+2*np.exp(-t/12);I=lambda t:.3*t+24*(1-np.exp(-t/12));close('F08','zero initial water depth',I(0),0);close('F08','integral of rate over interval',quad(rate,15,35)[0],I(35)-I(15));check('F08','rate positive and decreasing',np.all(np.diff(rate(np.linspace(0,60,101)))<0) and rate(60)>.3)
tr=.08;ts=.46;a=.08;n=1.7;g=lambda s:tr+(ts-tr)/(1+(a*s)**n)**(1-1/n);close('F09','saturation at zero suction',g(0),ts);check('F09','decreasing retention bounded by residual and saturated fractions',np.all(np.diff(g(np.linspace(0,100,101)))<0) and tr<g(100)<ts);close('F09','limit toward residual',g(1e16),tr,rtol=1e-7)
L=lambda c:100*.08*c/(1+.08*c);F=lambda c:12*c**.5;close('F10','zero-concentration responses',[L(0),F(0)],[0,0]);check('F10','Langmuir upper bound',L(1e6)<100);check('F10','Freundlich unbounded growth illustration',F(1e6)>100 and F(1e8)>F(1e6));check('F10','positive concave examples',np.all(np.diff(F(np.arange(1,61)),n=2)<0) and np.all(np.diff(L(np.arange(1,61)),n=2)<0))
# Counts and source mappings remain historical, not native implementation evidence.
check('STATIC','100 exports',len(re.findall(r'^export\(', (ROOT/'NAMESPACE').read_text(),re.M))==100)
check('STATIC','48 vignettes',len(list((ROOT/'vignettes').glob('*.Rmd')))==48)
check('STATIC','124 Rd files',len(list((ROOT/'man').glob('*.Rd')))==124)
check('STATIC','mapped vignette files exist',all((ROOT/p).exists() for row in rows for p in row['vignette_files'].split(';')))
with (META/'reference_and_static_checks.csv').open('w',newline='') as f:w=csv.writer(f);w.writerow(['group','check','status']);w.writerows(checks)
print(Counter((g if g in ('SVG','STATIC') else 'MATHEMATICAL',s) for g,_,s in checks));print('TOTAL',sum(s=='PASS' for _,_,s in checks),'/',len(checks));sys.exit(any(s=='FAIL' for _,_,s in checks))
