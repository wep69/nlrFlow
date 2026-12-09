"""Render the editable cheat sheet source to vector-text A4 landscape PDFs.
Requires Python 3 and reportlab; fonts are system-installed DejaVu Sans.
No R or Julia execution. All pages have explicit overflow assertions.
"""
from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from xml.sax.saxutils import escape
import re, csv, os
root=Path(__file__).resolve().parents[1]
base=root/'cheatsheet'; out=base/'pdf'; out.mkdir(exist_ok=True)
fontdir=Path(os.environ.get('NLRFLOW_FONT_DIR','/usr/share/fonts/truetype/dejavu'))
for name,fn in [('D','DejaVuSans.ttf'),('DB','DejaVuSans-Bold.ttf'),('DM','DejaVuSansMono.ttf')]:
    pdfmetrics.registerFont(TTFont(name,str(fontdir/fn)))
W,H=landscape(A4); navy='#133247'; teal='#126B68'; ink='#213949'; muted='#526577'; bg='#F4F7F8'; border='#CFDCE0'; amber='#A05C1E'
style=ParagraphStyle('body',fontName='D',fontSize=12,leading=16.3,textColor=HexColor(ink),spaceAfter=0)
formula=ParagraphStyle('formula',fontName='D',fontSize=13,leading=17.5,textColor=HexColor(navy))
heading=ParagraphStyle('heading',fontName='DB',fontSize=14.5,leading=18,textColor=HexColor(teal))
codefont=10.2
sheets=[]; sheet=page=card=None
for line in (base/'content.md').read_text().splitlines():
    if line.startswith('# CS'):
        ident,title,refs=line[2:].split(' | '); sheet={'id':ident,'title':title,'refs':refs,'pages':[]}; sheets.append(sheet)
    elif line.startswith('## '):
        num,title=line[3:].split(' | ');page={'num':int(num),'title':title,'cards':[]};sheet['pages'].append(page)
    elif line.startswith('### '):
        card={'title':line[4:],'lines':[]};page['cards'].append(card)
    elif line.strip(): card['lines'].append(line)
assert len(sheets)==10 and all(len(s['pages'])==2 for s in sheets)
assert all(len(p['cards'])==4 for s in sheets for p in s['pages'])
# Each public name appears in a grouped reference index, built from the exact source index.
api_map={
'CS01':'nl_audit nl_data nl_models nl_model_info nl_fit nl_fit_many nl_start nl_multistart nl_global_start nl_compare nl_select nl_diagnose nl_influence',
'CS02':'nl_interpret_parameters nl_curve_features nl_derive',
'CS03':'nl_boot nl_confint nl_confregion nl_curvature nl_predict nl_identify',
'CS04':'nl_censored nl_lrt nl_mean_variance nl_measurement_error nl_mixed nl_quantile nl_quantile_mixed nl_quantile_mixed_robust nl_robust nl_saemix nl_truncated nl_state_space nl_error_decompose',
'CS05':'nl_abc nl_ad nl_bayes nl_bayes_approx nl_bayes_compare nl_bayes_diagnose nl_bayes_rtmb nl_ppcheck nl_rtmb nl_sbc nl_surrogate nl_surrogate_validate nl_propagate',
'CS06':'nl_conformal nl_conformal_group nl_cv nl_model_average nl_simulate nl_design nl_sensitivity nl_structural_identify nl_gp_discrepancy nl_decision',
'CS07':'nl_dynamic nl_neural_ode nl_ode_fit nl_ode_sensitivity nl_ode_solve nl_pinn nl_sciml_available nl_sciml_info nl_sciml_setup nl_ude',
'CS08':'nl_control nl_discover nl_discriminate nl_dynamic_design nl_missing_physics nl_next_measurement nl_sequential_discovery nl_symbolic nl_ude_discover nl_validate_candidate',
'CS09':'nl_contrast nl_curve_contrast nl_curve_test nl_practical_effect nl_sciml_diagnose nl_sciml_interpret',
'CS10':'%>% nl_cache_clear nl_cache_info nl_capabilities nl_doctor nl_list_engines nl_migrate_fit nl_plot nl_plot_diagnostics nl_register_engine nl_report nl_save_plot nl_table nl_teach nl_tutor nl_wizard'}
exports=set(re.findall(r'^export\((.*?)\)',(root/'NAMESPACE').read_text(),re.M)); exports={x.strip('"') for x in exports}
allnames=[n for names in api_map.values() for n in names.split()]
assert set(allnames)==exports,(exports-set(allnames),set(allnames)-exports)
assert len(allnames)==len(exports)==100
# Companion index links a function to one primary sheet; not a promise that it has a worked example there.
with (base/'api_index.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['interface','primary_cheatsheet','manual'])
    for sid,names in api_map.items():
        for n in names.split():
            rd='pipe.Rd' if n=='%>%' else n+'.Rd';assert (root/'man'/rd).exists();w.writerow([n,sid,rd])

def para(c,text,x,y,w,sty):
    text=escape(text).replace('`','')
    p=Paragraph(text,sty);_,h=p.wrap(w,1000);p.drawOn(c,x,y-h);return y-h

def draw_card(c,card,x,top,w,h):
    c.setFillColor(HexColor('#FFFFFF'));c.setStrokeColor(HexColor(border));c.roundRect(x,top-h,w,h,9,fill=1,stroke=1)
    y=para(c,card['title'],x+13,top-12,w-26,heading)-7
    lines=card['lines'];i=0
    while i<len(lines):
        line=lines[i]
        if line=='CODE:':
            i+=1;code=[]
            while lines[i]!='ENDCODE': code.append(lines[i]);i+=1
            hh=12+len(code)*13.1
            c.setFillColor(HexColor(bg));c.roundRect(x+11,y-hh,w-22,hh,5,stroke=0,fill=1)
            c.setFillColor(HexColor(navy));c.setFont('DM',codefont)
            for j,l in enumerate(code):
                assert pdfmetrics.stringWidth(l,'DM',codefont)<w-34,(card['title'],l)
                c.drawString(x+17,y-12-j*13.1,l)
            y-=hh+7
        elif line.startswith('FORMULA: '):
            y=para(c,line[9:],x+13,y,w-26,formula)-5
        else: y=para(c,line,x+13,y,w-26,style)-5
        i+=1
    assert y>=top-h+7,(card['title'],round(y-(top-h),1))
    return y-(top-h)

def draw(c,s,p,global_page):
    c.setFillColor(HexColor(bg));c.rect(0,0,W,H,fill=1,stroke=0)
    c.setFillColor(HexColor(navy));c.rect(0,H-77,W,77,fill=1,stroke=0)
    c.setFillColor(HexColor('#7FE0D1'));c.setFont('DB',10);c.drawString(27,H-19,'nlrFlow   /   QUICK REFERENCE   /   '+s['id'])
    c.setFillColor(HexColor('#FFFFFF'));c.setFont('DB',22);c.drawString(27,H-44,s['title'])
    c.setFont('D',11);c.drawString(27,H-63,p['title']);c.drawRightString(W-27,H-63,f"{p['num']} / 2")
    left=26;gap=12;w=(W-2*left-gap)/2;top=H-90;h=(top-57-gap)/2
    remaining=[]
    for idx,card in enumerate(p['cards']):remaining.append(draw_card(c,card,left+(idx%2)*(w+gap),top-(idx//2)*(h+gap),w,h))
    c.setFillColor(HexColor(teal));c.setFont('DB',8.3);c.drawString(left,43,'RELATED API')
    names=api_map[s['id']].split();half=(len(names)+1)//2;names=names[:half] if p['num']==1 else names[half:]
    # Compact readable API reference over at most two lines.
    prefix=left+78; line=''; y=43
    c.setFont('DM',7.8);c.setFillColor(HexColor(ink))
    for name in names:
        trial=(line+'  '+name).strip()
        if pdfmetrics.stringWidth(trial,'DM',7.8)>W-left-prefix:
            c.drawString(prefix,y,line);y-=10;line=name
        else:line=trial
    if line:c.drawString(prefix,y,line)
    c.setStrokeColor(HexColor(border));c.line(left,26,W-left,26)
    c.setFont('D',8.1);c.setFillColor(HexColor(muted));c.drawString(left,13,f"Companions: {s['refs']}   |   Development 0.12.0.9017   |   R/Julia examples not run")
    c.drawRightString(W-left,13,f'{global_page:02d} / 20');c.showPage()
    return min(remaining)
combined=canvas.Canvas(str(base/'nlrFlow_cheatsheets_EN.pdf'),pagesize=(W,H),pageCompression=1)
combined.setTitle('nlrFlow | Ten scientific quick references');combined.setAuthor('nlrFlow documentation')
rows=[]
for s in sheets:
    individual=canvas.Canvas(str(out/(s['id']+'.pdf')),pagesize=(W,H),pageCompression=1)
    individual.setTitle(s['title']);individual.setAuthor('nlrFlow documentation')
    combined.bookmarkPage(s['id']);combined.addOutlineEntry(s['id']+' | '+s['title'],s['id'])
    for p in s['pages']:
        num=len(rows)+1;rem=draw(combined,s,p,num);draw(individual,s,p,num);rows.append((s['id'],p['num'],num,round(rem,2)))
    individual.save()
combined.save()
with (base/'layout_audit.csv').open('w',newline='') as f:
    w=csv.writer(f);w.writerow(['sheet','sheet_page','combined_page','minimum_card_bottom_clearance_pt']);w.writerows(rows)
print('Rendered',len(rows),'pages; minimum clearance',min(r[-1] for r in rows),'pt; indexed',len(allnames),'interfaces')
