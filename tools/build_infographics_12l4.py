"""Deterministic vector artwork for F21-F30. No fitted or invented observations.
Run from package root: python tools/build_infographics_12l4.py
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
plt.rcParams.update({'font.family':'DejaVu Sans','font.size':14,'text.color':NAVY,'axes.labelcolor':NAVY,'xtick.color':NAVY,'ytick.color':NAVY,'axes.edgecolor':GRAY,'svg.fonttype':'none','svg.hashsalt':'nlrFlow-12L4','mathtext.fontset':'dejavusans','axes.unicode_minus':True})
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

# Schematic illustrations and explicitly hypothetical analytic examples.
from matplotlib.patches import Rectangle
from itertools import combinations

def line(a,x,y,c=TEAL,**kw):a.plot(x,y,color=c,lw=2.5,**kw)
def clean(a):a.set_xticks([]);a.set_yticks([])
def legend(a,loc='best'):a.legend(loc=loc,fontsize=10,frameon=False)
def plain(f,i):
 a=panel(f,i,[.075+.30*i,.28,.25,.40]);a.set(xlim=(0,1),ylim=(0,1));a.axis('off');return a

def card(a,x,y,w,h,s,c=TEAL,fs=12):
 a.add_patch(FancyBboxPatch((x,y),w,h,boxstyle='round,pad=.012,rounding_size=.024',fc='white',ec=c,lw=1.5));a.text(x+w/2,y+h/2,s,ha='center',va='center',fontsize=fs,linespacing=1.25)
def arrow(a,x1,y1,x2,y2):a.annotate('',(x2,y2),(x1,y1),arrowprops={'arrowstyle':'-|>','color':GRAY,'lw':1.4})
# F21: separate prior prediction and posterior prediction, conceptual only.
f=base('F21',['Before observing data','Update with observations','Check the model'])
flow(f,0,['Specify prior p(θ)','Draw θ from prior','Simulate y from p(y | θ)','Prior predictive']);note(f,0,'Check plausible ranges\nbefore fitting',fs=12)
a=plain(f,1);card(a,.06,.72,.38,.18,'Prior\np(θ)',TEAL);card(a,.56,.72,.38,.18,'Likelihood\np(y | θ)',ORANGE);arrow(a,.25,.71,.42,.49);arrow(a,.75,.71,.58,.49);card(a,.13,.28,.74,.20,'Posterior\np(θ | y) ∝ p(y | θ)p(θ)',PURPLE,13);note(f,1,'Likelihood: function of θ\nwith observed y fixed',fs=12)
flow(f,2,['Draw θ from posterior','Simulate replicated y','Compare summaries\nwith observed data','Posterior predictive check']);note(f,2,'Not external predictive\nvalidation',fs=12);save(f,'F21')
# F22: deterministic, non-MCMC trace sketches, no diagnostic numbers.
f=base('F22',['Trace plots','Diagnostic signals','Investigate and rerun']);t=np.arange(85);z=np.sin(t*1.7)+.45*np.sin(t*.79)
for j in range(2):
 a=panel(f,0,[.11,.47-j*.19,.20,.14]);a.set_facecolor('white');a.spines[['top','right']].set_visible(False);clean(a)
 line(a,t,z*.15+(0 if j==0 else -.55),TEAL);line(a,t,.15*np.sin(t*2.13+.8)+(0 if j==0 else .55),ORANGE,ls='--');a.set_ylim(-.9,.9);a.set_title(['Mixing (schematic)','Separated (schematic)'][j],fontsize=11,pad=3)
note(f,0,'Iteration →\nIllustrative traces only',fs=12)
a=plain(f,1);card(a,.06,.69,.88,.22,'R-hat (rank-normalized)\nBetween / within chains',TEAL);card(a,.06,.37,.88,.22,'Effective sample size\nBulk and tail precision',ORANGE);card(a,.06,.05,.88,.22,'Divergences\nHMC-type sampling',PURPLE);note(f,1,'No single diagnostic\ncertifies adequacy',fs=12)
flow(f,2,['Inspect sampling signals','Revise parameterization\nor sampler','Rerun and compare','Investigate scientific model'],True);note(f,2,'Good sampling ≠\nscientific validation',fs=12);save(f,'F22')
# F23: conceptual rank patterns, no measured counts.
f=base('F23',['Simulate, fit, rank','Expected uniform ranks','Investigate deviations']);flow(f,0,['Simulate θ from prior','Simulate data given θ','Fit posterior','Rank true θ among draws']);note(f,0,'Repeat matched simulation\nand inference',fs=12)
a=plot(f,1,'Rank (0 to M)','Relative frequency');a.bar(np.arange(9),np.ones(9),color=TEAL,width=.84);clean(a);note(f,1,'M posterior draws; M+1 ranks\nunder exchangeable draws',fs=12)
for j,heights in enumerate([[1,.7,.43,.28,.23,.28,.43,.7,1],np.linspace(.15,1,9)]):
 a=panel(f,2,[.71,.48-j*.19,.20,.14]);a.bar(np.arange(9),heights,color=COL[j+1],width=.83);clean(a);a.spines[['top','right']].set_visible(False);a.set_title(['U-shaped','Sloped'][j],fontsize=11,pad=2)
note(f,2,'Schematic shapes only\nNo unique diagnosis',fs=12);save(f,'F23')
# F24: symbolic log likelihood matrix, no numeric PSIS diagnostics.
f=base('F24',['Pointwise log likelihood','PSIS-LOO','Compare like with like']);a=plain(f,0)
for j in range(4):
 for k in range(4):
  x=.21+k*.16;y=.72-j*.15;a.add_patch(Rectangle((x,y),.145,.13,fc='white',ec=TEAL if k!=2 else ORANGE,lw=1.4));a.text(x+.072,y+.065,r'$\ell_{%d%d}$'%(j+1,k+1),ha='center',va='center',fontsize=12)
a.text(.52,.91,'Independent held-out units →',ha='center',fontsize=11);a.text(.10,.52,'Posterior draws',rotation=90,ha='center',va='center',fontsize=11);note(f,0,r'$\ell_{si}=\log p(y_i\mid\theta_s)$'+'\nCurrent adapter: independent units',fs=12)
flow(f,1,['Raw importance ratios','Pareto-smoothed weights','Pareto-k diagnostic','Flag unreliable approximation']);note(f,1,'Refit or revise when needed\nNo universal threshold shown',fs=12)
flow(f,2,['Comparable predictive target','Same data and held-out units','Compare predictive scores','Assess approximation quality']);note(f,2,'Not row-wise validation\nof dependent groups',fs=12);save(f,'F24')
# F25: partitions explicitly illustrative; row, group and temporal target.
f=base('F25',['New row','New group','Future']);row_test=set(np.random.default_rng(125).choice(30,8,replace=False))
for i in range(3):
 a=plain(f,i)
 for j in range(5):
  for k in range(6):
   train=((j*6+k) not in row_test if i==0 else j not in [1,4] if i==1 else k<4)
   a.scatter(.14+.135*k,.83-.145*j,s=115,marker='s' if train else 'D',color=TEAL if train else ORANGE)
  if i==1:a.text(.02,.83-.145*j,f'G{j+1}',va='center',fontsize=10)
 if i==2:a.axvline(.14+.135*3.5,ls='--',color=GRAY);a.text(.49,.08,'Time →',ha='center',fontsize=12)
 f.text(.145+.30*i,.252,'■ Training',color=TEAL,ha='center',fontsize=12);f.text(.255+.30*i,.252,'◆ Test',color=ORANGE,ha='center',fontsize=12)
 note(f,i,['Independent rows only','Complete groups held out','Earlier train; later test'][i]+'\nNo leakage: preprocess in train',y=.194,fs=12)
save(f,'F25')
# F26: one score per group, different targets.
f=base('F26',['Independent groups','Joint coverage','Random-row coverage']);a=plain(f,0)
for j,(lab,c) in enumerate([('Training',TEAL),('Calibration',ORANGE),('Unseen group',PURPLE)]):
 y=.78-j*.32;card(a,.04,y,.92,.19,lab,c,13)
 if j<2:arrow(a,.5,y-.015,.5,y-.115)
note(f,0,'Independent calibration groups\nFixed exchangeable-group protocol',fs=11)
for i in [1,2]:
 a=plain(f,i);selected=[3,1,2] if i==2 else [2,3,1]
 for j in range(3):
  y=.83-j*.27;a.text(.01,y,f'G{j+1}',fontsize=10,va='center')
  for k in range(4):
   a.scatter(.19+.17*k,y,s=125,facecolors=ORANGE if k==selected[j] else 'white',edgecolors=ORANGE if k==selected[j] else GRAY,marker='D' if k==selected[j] else 'o',linewidth=1.6)
  a.text(.5,y-.10,'Max score' if i==1 else 'Uniform row draw',ha='center',fontsize=11)
 note(f,i,('Maximum residual score per group\nJoint trajectory target' if i==1 else 'One random row per group\nNot simultaneous coverage'),fs=11)
f.text(.5,.128,'Insufficient scores → unbounded interval',ha='center',fontsize=11,color=NAVY);save(f,'F26')
# F27: hypothetical deterministic candidate functions, not fitted data.
f=base('F27',['Candidate predictions','Two weighting objectives','Weighted prediction']);x=np.linspace(0,5,240);curves=np.array([1-np.exp(-x),x/(1+x),1-np.exp(-.5*x)]);weights=np.array([.4,.35,.25]);mix=weights@curves
a=plot(f,0,'Predictor','Response');
for j,c in enumerate(curves):line(a,x,c,COL[j],ls=['-','--',':'][j],label=f'M{j+1}')
legend(a,'lower right');note(f,0,'Hypothetical candidates\nSame target and scale',fs=12)
a=plain(f,1);card(a,.04,.61,.92,.29,'Information weights\nRelative information criteria',TEAL);card(a,.04,.18,.92,.29,'Predictive stacking\nHeld-out predictions',ORANGE);note(f,1,'Distinct objectives\nNot posterior model probabilities',fs=11)
a=plot(f,2,'Predictor','Response');
for j,c in enumerate(curves):line(a,x,c,COL[j],ls=['-','--',':'][j],alpha=.35)
line(a,x,mix,NAVY,label='Weighted prediction');legend(a,'lower right');note(f,2,r'$w_m\geq0,\ \sum_m w_m=1$'+'\nIllustrative weights: .40, .35, .25\nIndependent assessment on outer test',fs=11);save(f,'F27')
# F28: saturation sensitivities; early-window near-collinearity and quadratic loss ridge.
f=base('F28',['Sensitivity columns','Likelihood ridge','New measurements']);t=np.linspace(.01,.45,120);s1=lambda t:1-np.exp(-t);s2=lambda t:t*np.exp(-t)
a=plot(f,0,'Early time','Scaled sensitivity');line(a,t,s1(t),TEAL,label='A');line(a,t,s2(t),ORANGE,ls='--',label='k');legend(a,'upper left');note(f,0,'A = k = 1; early sampling\nNear-proportional columns',fs=12)
J=np.column_stack([s1(t),s2(t)]);I=J.T@J;d=np.linspace(-2,2,240);xx,yy=np.meshgrid(d,d);q=I[0,0]*xx**2+2*I[0,1]*xx*yy+I[1,1]*yy**2;a=plot(f,1,'ΔA','Δk');a.contour(xx,yy,q,levels=[.003,.008,.015,.025],colors=[PURPLE],linewidths=1.8);a.set_aspect('equal');note(f,1,'Local quadratic loss contours\nNot a structural proof',fs=12)
a=plot(f,2,'Time','Scaled sensitivity');tt=np.linspace(0,4,200);line(a,tt,s1(tt),TEAL,label='A');line(a,tt,s2(tt),ORANGE,ls='--',label='k');a.axvspan(.01,.45,color=GRAY,alpha=.13);a.axvline(3,color=PURPLE,ls=':');legend(a,'center right');note(f,2,'Measure where sensitivities differ\nRe-evaluate precision',fs=11);save(f,'F28')
# F29: Morris schematic paths; conceptual scatter and set decomposition without numeric indices.
f=base('F29',['Morris screening','Elementary effects','Sobol variance shares']);a=plot(f,0,'Input 1','Input 2',(0,1),(0,1));clean(a)
for j,xy in enumerate([[(.1,.1),(.45,.1),(.45,.45)],[(.85,.8),(.5,.8),(.5,.45)],[(.2,.8),(.2,.45),(.55,.45)]]):
 x,y=np.array(xy).T;line(a,x,y,COL[j],marker='o');
note(f,0,'One input changes per step\nRepeat across trajectories',fs=12)
a=plot(f,1,'Mean absolute effect (µ*)','Interaction or nonlinearity (σ)',(0,1),(0,1));clean(a);a.scatter([.15,.72,.79],[.13,.22,.79],s=90,color=COL);a.text(.19,.16,'A',fontsize=12);a.text(.76,.25,'B',fontsize=12);a.text(.83,.82,'C',fontsize=12);note(f,1,'σ alone cannot separate\ninteractions from nonlinearity',fs=11)
a=plain(f,2);card(a,.06,.65,.88,.23,'Sobol S1\nMain effect of input i',TEAL);card(a,.06,.27,.88,.25,'Total ST\nMain + all interactions\ninvolving input i',PURPLE);arrow(a,.5,.64,.5,.53);note(f,2,'Standard decomposition:\nindependent inputs',fs=12);save(f,'F29')
# F30: choose best two distinct times then greedily add distinct candidates.
f=base('F30',['Candidate times','Local information','Selected times']);t=np.array([.25,.5,1,1.5,2,3,4,5]);J=np.column_stack([s1(t),s2(t)]);score=lambda ids:np.linalg.slogdet(J[list(ids)].T@J[list(ids)])[1];pair=max(combinations(range(len(t)),2),key=score);third=max((i for i in range(len(t)) if i not in pair),key=lambda i:score((*pair,i)));selected=sorted((*pair,third));tt=np.linspace(0,5,250)
for i in [0,2]:
 a=plot(f,i,'Time','Sensitivity',(0,5.2),(0,1.06));line(a,tt,s1(tt),TEAL,label='A');line(a,tt,s2(tt),ORANGE,ls='--',label='k');ii=np.arange(len(t)) if i==0 else selected;a.scatter(t[ii],np.full(len(ii),.035),marker='D',color=PURPLE,s=38,zorder=5);legend(a,'center right');note(f,i,'Candidate observation grid' if i==0 else 'Local greedy selection (not global)\nCheck feasibility and uncertainty',fs=11)
a=plain(f,1);card(a,.06,.68,.88,.20,'Candidate Jacobian rows',TEAL);arrow(a,.5,.67,.5,.52);card(a,.06,.31,.88,.20,r'$I=J^T W J$'+'\nLocal information',ORANGE,15);note(f,1,'Illustration: A = k = 1, W = identity\nBest pair; then greedy log-det gain',fs=11);save(f,'F30')
