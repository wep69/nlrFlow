"""Deterministic vector artwork for F01-F10. No fitted or invented observations.
Run from package root: python tools/build_infographics_12l2.py
Optional previews: --previews <directory>. Requires NumPy, Matplotlib.
"""
import argparse,csv,math,re
from xml.sax.saxutils import escape
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
from matplotlib.lines import Line2D
from collections import Counter

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'inst/infographics'; OUT.mkdir(exist_ok=True)
P=argparse.ArgumentParser();P.add_argument('--previews',type=Path);args=P.parse_args()
if args.previews: args.previews.mkdir(parents=True,exist_ok=True)
NAVY='#17324D'; TEAL='#007C83'; ORANGE='#D97706'; PURPLE='#72569A'; GRAY='#6B7280'; PALE='#F3F7F8'
COL=[TEAL,ORANGE,PURPLE]
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':14,'text.color':NAVY,'axes.labelcolor':NAVY,'xtick.color':NAVY,'ytick.color':NAVY,'axes.edgecolor':GRAY,'svg.fonttype':'none','svg.hashsalt':'nlrFlow-12L2','mathtext.fontset':'dejavusans','axes.unicode_minus':True})
manifest={r['id']:r for r in csv.DictReader((ROOT/'inst/metadata/editorial_12L_1/prompt_manifest.csv').open())}

def base(id,heads,recorded=False):
    f=plt.figure(figsize=(15,10),facecolor='white')
    f.text(.06,.94,'nlrFlow',fontsize=17,weight='bold',color=TEAL,va='center')
    f.text(.94,.94,id,fontsize=17,weight='bold',color=GRAY,ha='right',va='center')
    f.text(.06,.875,manifest[id]['title_en'],fontsize=30,weight='bold',va='center')
    f.add_artist(Line2D([.06,.94],[.825,.825],transform=f.transFigure,color=TEAL,lw=2))
    for i,h in enumerate(heads):
        x=.06+i*.30
        f.add_artist(FancyBboxPatch((x,.145),.28,.645,boxstyle='round,pad=0.005,rounding_size=0.014',transform=f.transFigure,facecolor=PALE,edgecolor='#D7E2E5',lw=1,zorder=-10))
        f.text(x+.015,.75,chr(65+i),color=COL[i],fontsize=18,weight='bold',va='center')
        f.text(x+.045,.75,h,fontsize=15,weight='bold',va='center')
    f.add_artist(Line2D([.06,.94],[.115,.115],transform=f.transFigure,color='#D7E2E5',lw=1))
    f.text(.5,.07,f'nlrFlow | {id} | '+('Recorded counts only' if recorded else 'Conceptual illustration'),ha='center',va='center',fontsize=12,color=GRAY)
    return f

def panel(f,i,rect=None):
    x=.06+i*.30
    return f.add_axes(rect or [x+.05,.30,.20,.36],facecolor='none')

def plot(f,i,xlabel,ylabel,xlim=None,ylim=None):
    ax=panel(f,i);ax.spines[['top','right']].set_visible(False)
    ax.set(xlabel=xlabel,ylabel=ylabel)
    if xlim:ax.set_xlim(xlim)
    if ylim:ax.set_ylim(ylim)
    ax.grid(alpha=.16);ax.tick_params(labelsize=11)
    return ax

def note(f,i,s,y=.205,fs=13):
    f.text(.20+i*.30,y,s,ha='center',va='center',fontsize=fs,linespacing=1.5)

def flow(f,i,items,loop=False):
    ax=panel(f,i,[.075+i*.30,.235,.25,.46]);ax.set(xlim=(0,1),ylim=(0,1));ax.axis('off')
    ys=np.linspace(.85,.12,len(items))
    for j,(y,s) in enumerate(zip(ys,items)):
        ax.add_patch(FancyBboxPatch((.09,y-.075),.78,.15,boxstyle='round,pad=.014,rounding_size=.022',fc='white',ec=COL[i],lw=1.8))
        ax.text(.48,y,s,ha='center',va='center',fontsize=13,weight='medium',linespacing=1.15)
        if j<len(ys)-1:ax.annotate('',(.48,ys[j+1]+.08),(.48,y-.08),arrowprops=dict(arrowstyle='-|>',color=COL[i],lw=1.6))
    if loop:
        ax.add_patch(FancyArrowPatch((.88,ys[-1]),(.88,ys[0]),connectionstyle='arc3,rad=.17',arrowstyle='-|>',mutation_scale=13,ls='--',color=GRAY,lw=1.5))
        ax.text(.96,.49,'Revise',rotation=90,va='center',ha='center',fontsize=10,color=GRAY)
    return ax

def connect(f,i):
    f.add_artist(FancyArrowPatch((.34+.30*i,.48),(.36+.30*i,.48),transform=f.transFigure,arrowstyle='-|>',mutation_scale=12,color=GRAY,lw=1.4,zorder=8))

def save(f,id):
    stem=manifest[id]['asset_stem'];path=OUT/(stem+'.svg');f.savefig(path,metadata={'Date':None,'Creator':'nlrFlow deterministic vector artwork'},facecolor='white')
    source=path.read_text(encoding='utf-8');source=re.sub(r'(<svg\b[^>]*>)',lambda m:m.group(1)+'\n<title>'+escape(manifest[id]['title_en'])+'</title>\n<desc>'+escape(manifest[id]['alt_text'])+'</desc>',source,count=1);path.write_text(source,encoding='utf-8')
    if args.previews:f.savefig(args.previews/(stem+'.png'),dpi=100,facecolor='white')
    plt.close(f)

f=base('F01',['Study design','Fit and diagnose','Validate and report'])
flow(f,0,['Study question','Experimental unit','Response and\ncovariates']);flow(f,1,['Candidate equations','Starting values','Fit','Diagnose:\nadmissibility and residuals'],True);flow(f,2,['Independent\nvalidation','Interpret','Report']);note(f,1,'Revision may be needed',fs=11);connect(f,0);connect(f,1);save(f,'F01')

f=base('F02',['Linear coefficients','Nonlinear rate parameter','Parameter dependence'])
x=np.linspace(0,5,201);a=plot(f,0,'x','Response', (0,5));a.plot(x,1+.5*x+.3*x*x,color=TEAL,lw=3);note(f,0,r'$y=a+bx+cx^2$'+'\nLinear in a, b, c',fs=16)
a=plot(f,1,'x','Response',(0,5));a.plot(x,6*(1-np.exp(-.7*x)),color=ORANGE,lw=3);note(f,1,r'$y=A(1-e^{-kx})$'+'\nNonlinear in k',fs=16)
f.text(.80,.61,r'$a\cdot 1+b\cdot x+c\cdot x^2$',ha='center',fontsize=22,color=TEAL);f.text(.80,.54,'Linear coefficients',ha='center',fontsize=14);f.text(.80,.42,r'$A(1-\exp(-kx))$',ha='center',fontsize=21,color=ORANGE);f.text(.80,.35,'k inside the exponent',ha='center',fontsize=14);note(f,2,'Nonlinear in x ≠\nnonlinear in parameters',fs=15);save(f,'F02')

f=base('F03',['Objective contours','Multiple starting values','Acceptance checks'])
xx=np.linspace(-2,2,250);yy=np.linspace(-1.7,1.7,250);X,Y=np.meshgrid(xx,yy);Z=(X**2-1)**2+Y**2+.25*X
# Deterministic gradient-descent paths, schematic objective, not software fitting output.
for i in [0,1]:
    a=plot(f,i,r'$\theta_1$',r'$\theta_2$',(-2,2),(-1.7,1.7));a.contour(X,Y,Z,levels=[-.1,.15,.4,.75,1.1,1.8,3,5,8],colors=GRAY,linewidths=.9);a.set_xticks([]);a.set_yticks([])
    roots=sorted(r.real for r in np.roots([4,0,-4,.25]) if abs(r.imag)<1e-9);mins=[roots[0],roots[-1]];a.scatter(mins,[0,0],marker='x',s=70,color=[TEAL,ORANGE],zorder=4)
    if i==0:
        a.annotate('Lower\nobjective',(mins[0],0),(-1.9,-1.2),fontsize=11,arrowprops={'arrowstyle':'->','color':TEAL});a.annotate('Local\nminimum',(mins[1],0),(.65,1.05),fontsize=11,arrowprops={'arrowstyle':'->','color':ORANGE})
    else:
        for start,c in zip([(-1.65,1.3),(1.7,1.3),(.35,-1.4)],COL):
            pts=[np.array(start)];
            for _ in range(80):
                u,v=pts[-1];pts.append(pts[-1]-.035*np.array([4*u*(u*u-1)+.25,2*v]))
            pts=np.array(pts);a.plot(*pts.T,color=c,lw=2);a.scatter(*pts[0],s=35,color=c,marker='o');a.annotate('',xy=pts[6],xytext=pts[1],arrowprops={'arrowstyle':'->','color':c})
        note(f,1,'Starting values: circles\nMinima: crosses')
flow(f,2,['Finite objective','Convergence','Check admissibility','Residual diagnostics']);note(f,2,'Convergence ≠ validity',fs=12);save(f,'F03')

f=base('F04',['Shared upper asymptote','Inflection times','Response at inflection'])
t=np.linspace(0,20,501);nu=2.;s=2.;mL=7.;mG=10.;mR=15.;ti=[mL,mG,mR-s*np.log(nu)]
fun=[lambda x:1/(1+np.exp(-(x-mL)/s)),lambda x:np.exp(-np.exp(-(x-mG)/s)),lambda x:(1+np.exp(-(x-mR)/s))**(-1/nu)]
frac=[.5,1/np.e,(1+nu)**(-1/nu)];half=[mL,mG-s*np.log(np.log(2)),mR-s*np.log(2**nu-1)]
a=plot(f,0,'Time','Response / A',(0,20),(0,1.07));styles=['-','--','-.'];names=['Logistic','Gompertz','Richards']
for g,c,ls,n,inf,h in zip(fun,COL,styles,names,ti,half):
    a.plot(t,g(t),color=c,ls=ls,lw=2.6,label=n);a.scatter(inf,g(inf),c=c,s=45,zorder=5);a.scatter(h,.5,facecolors='white',edgecolors=c,s=42,zorder=5)
a.axhline(1,ls=':',color=GRAY);a.legend(loc='lower right',fontsize=10,frameon=False);note(f,0,'Upper asymptote A\n● Inflection   ○ Half-response',fs=11)
for j,(n,formula) in enumerate(zip(names,[r'$t_i=x_{mid}$',r'$t_i=x_{mid}$',r'$t_i=x_{mid}-scal\,\log(\nu)$'])):
    f.text(.50,.62-j*.14,n,ha='center',fontsize=15,color=COL[j],weight='bold');f.text(.50,.565-j*.14,formula,ha='center',fontsize=18)
a=plot(f,2,'','Response / A',None,(0,1));a.bar(range(3),frac,color=COL,width=.57);a.set_xticks(range(3),['Logistic','Gompertz','Richards'],rotation=18,ha='right',fontsize=10);a.axhline(.5,color=GRAY,ls=':');
for j,(v,l) in enumerate(zip(frac,[r'$1/2$',r'$1/e$',r'$(1+\nu)^{-1/\nu}$'])):a.text(j,v+.05,l,ha='center',fontsize=13)
note(f,2,r'$\nu=2$ (illustrative)'+'\nInflection need not be half-response',fs=11);save(f,'F04')

f=base('F05',['Accumulated mass','Absolute growth rate','Acceleration'])
t=np.linspace(0,30,501);K=20.;r=.3;m=14.;p=1/(1+np.exp(-r*(t-m)));y=K*p;d=K*r*p*(1-p);dd=K*r*r*p*(1-p)*(1-2*p)
for i,(vals,lab) in enumerate(zip([y,d,dd],['Mass (g)','Growth rate (g/day)','Acceleration (g/day²)'])):
    a=plot(f,i,'Time (day)',lab,(0,30));a.plot(t,vals,color=COL[i],lw=3);a.axvline(m,ls='--',color=GRAY,lw=1.5)
    if i==0:
        threshold=15.;cross=m+np.log(threshold/(K-threshold))/r;a.axhline(threshold,color=ORANGE,ls=':');a.scatter(cross,threshold,c=ORANGE);a.annotate('Threshold',(cross,threshold),(5,17),fontsize=11,arrowprops={'arrowstyle':'->','color':ORANGE})
    elif i==1:a.scatter(m,K*r/4,c=ORANGE);a.annotate('Maximum rate',(m,K*r/4),(16,1.25),fontsize=11,arrowprops={'arrowstyle':'->','color':ORANGE})
    else:a.axhline(0,color=GRAY,lw=1);a.scatter(m,0,c=PURPLE)
    note(f,i,['Inflection ≠ maximum mass','Inflection: maximum rate','Inflection: zero acceleration'][i],fs=12)
save(f,'F05')

raw=list(csv.DictReader((ROOT/'inst/extdata/okra_growth_raw.csv').open()));means=list(csv.DictReader((ROOT/'inst/extdata/okra_growth_means.csv').open()));counts=Counter(r['day_after_flowering'] for r in raw);assert len(raw)==530 and len(counts)==10 and set(counts.values())=={53} and len(means)==10 and all(int(r['n'])==53 for r in means)
f=base('F06',['Recorded observations','Derived summaries','Unconfirmed hierarchy'],True)
flow(f,0,['530 recorded rows','10 sampling days','53 rows/day']);flow(f,1,['Group rows by day','Calculate means\nfor each response','10 means per response\n(count retained)']);flow(f,2,['Plant / fruit / plot\nidentity unknown','Length unit unknown','Row ID is not an\nexperimental-unit ID']);note(f,1,'Same records, not\nan independent validation set',fs=11);note(f,2,'Unit and hierarchy unconfirmed',fs=11);connect(f,0);save(f,'F06')

f=base('F07',['Mitscherlich','Linear plateau','Quadratic plateau'])
x=np.linspace(0,12,301);B=6.;A=10.;b1=2.;b2=-b1/(2*B)
ys=[A-8*np.exp(-.35*x),2+8*np.minimum(x,B)/B,2+b1*np.minimum(x,B)+b2*np.minimum(x,B)**2]
for i,v in enumerate(ys):
    a=plot(f,i,'Dose','Response',(0,12),(0,11));a.plot(x,v,color=COL[i],lw=3)
    if i==0:a.axhline(A,color=GRAY,ls='--');a.text(1,10.25,'Asymptote',fontsize=11)
    else:a.axvline(B,color=GRAY,ls='--');a.scatter(B,ys[i][np.argmin(abs(x-B))],c=COL[i]);a.text(B+.35,1,'B',fontsize=13)
    note(f,i,['Asymptote only\nNo finite knot','Sharp join at B',r'$B=-b_1/(2b_2)$'+'\n'+r'$b_1>0,\ b_2<0$'][i],fs=14)
save(f,'F07')

f=base('F08',['Cumulative water depth','Instantaneous rate','Integrate rate'])
t=np.linspace(0,60,301);rate=lambda t:.3+2*np.exp(-t/12);I=lambda t:.3*t+24*(1-np.exp(-t/12));a=plot(f,0,'Time (min)','Cumulative infiltration (mm)',(0,60));a.plot(t,I(t),color=TEAL,lw=3);note(f,0,r'$I(0)=0$'+'\nIncreasing accumulated depth',fs=13)
a=plot(f,1,'Time (min)','Infiltration rate (mm/min)',(0,60),(0,2.5));a.plot(t,rate(t),color=ORANGE,lw=3);a.axhline(.3,ls=':',color=GRAY);note(f,1,r'$dI/dt>0$'+'\nDeclines to a positive steady rate',fs=12)
a=plot(f,2,'Time (min)','Infiltration rate (mm/min)',(0,60),(0,2.5));a.plot(t,rate(t),color=PURPLE,lw=3);tt=np.linspace(15,35,101);a.fill_between(tt,0,rate(tt),color=PURPLE,alpha=.25);a.text(25,.26,r'$\Delta I$',ha='center',fontsize=14);a.axvline(15,color=GRAY,ls=':');a.axvline(35,color=GRAY,ls=':');note(f,2,'ΔI = ∫ I′(t) dt\nFrom t₁ to t₂ (interval Δt)',fs=15);save(f,'F08')

f=base('F09',['Retention curve','van Genuchten equation','Units and constraints'])
s=np.linspace(0,100,401);tr=.08;ts=.46;alpha=.08;n=1.7;theta=tr+(ts-tr)/(1+(alpha*s)**n)**(1-1/n)
a=plot(f,0,'Suction magnitude (kPa)','Volumetric water fraction',(0,100),(0,.52));a.plot(s,theta,color=TEAL,lw=3);a.axhline(ts,color=GRAY,ls=':');a.axhline(tr,color=GRAY,ls=':');a.text(46,ts+.012,r'$\theta_s$'+' Saturated fraction',fontsize=10);a.text(46,tr-.045,r'$\theta_r$'+' Residual fraction',fontsize=10);note(f,0,'s ≥ 0; zero suction at left',fs=13)
f.text(.50,.55,r'$\theta=\theta_r+\frac{\theta_s-\theta_r}{[1+(\alpha s)^n]^{1-1/n}}$',ha='center',fontsize=22,color=TEAL);note(f,1,'Unsaturated retention\n(not hydraulic conductivity)',fs=13)
for j,spec in enumerate([r'$0\leq\theta_r<\theta_s\leq1$',r'$n>1,\ \alpha>0$',r'$[\alpha]=\mathrm{kPa}^{-1}$',r'$1/\alpha$: suction scale']):f.text(.80,.64-j*.095,spec,ha='center',fontsize=17)
note(f,2,'Fractions, not percentages\n1/α is not measured air-entry pressure',fs=11);save(f,'F09')

f=base('F10',['Langmuir','Freundlich','Extrapolation domain'])
c=np.linspace(0,60,301);qmax=100.;K=.08;Kf=12.;n=2.;l=qmax*K*c/(1+K*c);fr=Kf*c**(1/n)
for i,y in enumerate([l,fr]):
    a=plot(f,i,'Equilibrium concentration (mg/L)','Sorbed P (mg/kg)',(0,60),(0,115));a.plot(c,y,color=COL[i],lw=3)
    if i==0:a.axhline(qmax,color=GRAY,ls=':');a.text(30,104,'Finite asymptote',fontsize=11)
    note(f,i,[r'$q=\frac{q_{max}KC}{1+KC}$'+'\nK: reciprocal concentration',r'$q=K_f C^{1/n}$'+'\n'+r'$n>1$; no finite saturation'][i],fs=14)
a=plot(f,2,'Equilibrium concentration (mg/L)','Sorbed P (mg/kg)',(0,60),(0,115));a.axvspan(0,20,color=TEAL,alpha=.08);a.axvline(20,color=GRAY,ls=':')
for y,c0,ls in [(l,TEAL,'-'),(fr,ORANGE,'--')]:
    idx=c<=20;a.plot(c[idx],y[idx],color=c0,lw=2.7,ls=ls);a.plot(c[~idx],y[~idx],color=c0,lw=2.2,ls=':')
a.text(9,109,'Illustrative\nobserved domain',ha='center',va='top',fontsize=10);a.text(40,109,'Extrapolation',ha='center',va='top',fontsize=10);note(f,2,'Kf depends on units and exponent\nFit alone does not prove mechanism',fs=11);save(f,'F10')
print('Generated',len(list(OUT.glob('F*.svg'))),'SVG assets')
