from pathlib import Path
import csv,json,sys
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
misx=[77.6,114.9,141.1,190.8,239.9,289,332.8,378.4,434.8,477.3,536.8,593.1,689.1,760]
misy=[10.07,14.73,17.94,23.93,29.61,35.18,40.02,44.82,50.76,55.05,61.01,66.40,75.47,81.78]
base='https://www.itl.nist.gov/div898/strd/nls/data/LINKS/DATA/'
C=[];D=[];P=[]
def add(name,level,x,y,starts,cert,se,rss,sd,df,rawdf,rhs,registered,mapping):
 url=base+name+'.dat';C.append(dict(case=name,difficulty=level,n=len(x),p=len(cert),rss=rss,residual_sd=sd,df=df,ascii_df=rawdf,rhs=rhs,registered=registered,mapping=mapping,source=url,certification_note='ASCII df=9; official certified HTML df=11: https://itl.nist.gov/div898/strd/nls/data/LINKS/v-ratkowsky3.shtml' if df!=rawdf else 'ASCII agrees with n-p'))
 D.extend(dict(case=name,row=i+1,x=a,y=b) for i,(a,b) in enumerate(zip(x,y)))
 P.extend(dict(case=name,parameter='b'+str(i+1),start1=a,start2=b,certified=c,certified_se=s) for i,(a,b,c,s) in enumerate(zip(*starts,cert,se)))
add('Misra1a','Lower',misx,misy,[[500,.0001],[250,.0005]],[238.94212918,.00055015643181],[2.7070075241,7.2668688436e-6],.12455138894,.10187876330,12,12,'b1*(-expm1(-b2*x))','','Fixed zero origin; unrestricted monomolecular has extra parameter')
add('Misra1d','Average',misx,misy,[[500,.0001],[450,.0003]],[437.36970754,.00030227324449],[3.6489174345,2.9334354479e-6],.056419295283,.068568272111,12,12,'b1*b2*x/(1+b2*x)','michaelis_menten','Vmax=b1; Km=1/b2')
add('BoxBOD','Higher',[1,2,3,5,7,10],[109,149,149,191,213,224],[[1,1],[100,.75]],[213.80940889,.54723748542],[12.354515176,.10455993237],1168.0088766,17.088072423,4,4,'b1*(-expm1(-b2*x))','','Fixed zero origin')
add('Rat42','Higher',[9,14,21,28,42,57,63,70,79],[8.93,10.8,18.59,22.33,39.35,56.11,61.73,64.62,67.08],[[100,1,.1],[75,2.5,.07]],[72.462237576,2.6180768402,.067359200066],[1.7340283401,.088295217536,.0034465663377],8.0565229338,1.1587725499,6,6,'b1*stats::plogis(b3*x-b2)','logistic','Asym=b1; xmid=b2/b3; scal=1/b3')
add('Rat43','Higher',list(range(1,16)),[16.08,33.83,65.8,97.2,191.55,326.2,386.87,520.53,590.03,651.92,724.93,699.56,689.96,637.56,717.41],[[100,10,1,1],[700,5,.75,1.3]],[699.64151270,5.2771253025,.75962938329,1.2792483859],[16.302297817,2.0828735829,.19566123451,.68761936385],8786.4049080,28.262414662,11,9,'b1*exp(-log1p(exp(b2-b3*x))/b4)','richards','Asym=b1; xmid=b2/b3; scal=1/b3; nu=b4')
add('Eckerle4','Higher',[400,405,410,415,420,425,430,435,436.5,438,439.5,441,442.5,444,445.5,447,448.5,450,451.5,453,454.5,456,457.5,459,460.5,462,463.5,465,470,475,480,485,490,495,500],[.0001575,.0001699,.0002350,.0003102,.0004917,.0008710,.0017418,.0046400,.0065895,.0097302,.0149002,.0237310,.0401683,.0712559,.1264458,.2073413,.2902366,.3445623,.3698049,.3668534,.3106727,.2078154,.1164354,.0616764,.0337200,.0194023,.0117831,.0074357,.0022732,.0008800,.0004579,.0002345,.0001586,.0001143,.0000710],[[1,10,500],[1.5,5,450]],[1.5543827178,4.0888321754,451.54121844],[.015408051163,.046803020753,.046800518816],.0014635887487,.0067629245447,32,32,'(b1/b2)*exp(-0.5*((x-b3)/b2)^2)','','Fixed zero baseline; unrestricted gaussian_peak has extra parameter')
# Source data are transcribed numeric values, not original ASCII byte copies.
for name,rows in [('nist_cases.csv',C),('nist_observations.csv',D),('nist_parameters.csv',P)]:
 with (out/name).open('w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
assert len(D)==93
