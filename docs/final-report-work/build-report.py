from pathlib import Path
from xml.sax.saxutils import escape
from io import BytesIO
import re
from docx import Document
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_TAB_ALIGNMENT, WD_TAB_LEADER
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph, Table, TableStyle, Image
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from PIL import Image as PILImage, ImageDraw, ImageFont

out=Path('outputs')
for name,f in [('T','times'),('TB','timesbd'),('TI','timesi')]:
    pdfmetrics.registerFont(TTFont(name, f'C:/Windows/Fonts/{f}.ttf'))
W,H=A4
left,right,top,bottom=85,57,57,57
width=W-left-right
title='An AI-Powered Mobile Symptom Checker Application for Early Disease Risk Assessment Using Explainable Machine Learning'
names=['M Talha Ikram (Roll No. 200)','Malik Yousaf (Roll No. 198)','Alishay Khan (Roll No. 178)']
project=Path.home()/'Desktop'/'SympCare'
logo=None
try:
    from pypdf import PdfReader
    for item in PdfReader(Path.home()/'Downloads'/'fyp-proposal-checker.pdf').pages[0].images:
        im=PILImage.open(BytesIO(item.data))
        if .7 < im.width/im.height < 1.3:
            logo=Path('work/report-logo.png')
            im.convert('RGBA').save(logo)
            break
except Exception:
    pass

def p(text,kind='body'):
    return (kind,text)

def diagram(identifier, spec):
    img=PILImage.new('RGB',(1260,310 if ';' in spec else 214),'white')
    dr=ImageDraw.Draw(img)
    font=ImageFont.truetype('C:/Windows/Fonts/timesbd.ttf',28)
    small=ImageFont.truetype('C:/Windows/Fonts/times.ttf',26)
    if ';' in spec:
        for i,line in enumerate(spec.split(';')):
            a,b=line.split(' 1 to many ')
            y=12+i*74
            for x,s in [(65,a),(740,b)]:
                dr.rounded_rectangle((x,y,x+460,y+56),10,fill='#edf2f7',outline='#547089',width=2)
                dr.text((x+230,y+28),s,font=font,fill='#142b42',anchor='mm')
            dr.line((525,y+28,740,y+28),fill='#547089',width=3)
            dr.rectangle((578,y+13,688,y+43),fill='white')
            dr.text((633,y+28),'1 to many',font=small,fill='#142b42',anchor='mm')
    else:
        labels=spec.split(' > ')
        n=len(labels)
        for i,label in enumerate(labels):
            x=12+i*1240/n
            box=1240/n-32
            dr.rounded_rectangle((x,26,x+box,188),16,fill='#edf2f7',outline='#547089',width=2)
            words=label.split()
            lines=['']
            for word in words:
                candidate=(lines[-1]+' '+word).strip()
                if lines[-1] and dr.textlength(candidate,font=font)>box-16:
                    lines.append(word)
                else:
                    lines[-1]=candidate
            for j,line in enumerate(lines):
                dr.text((x+box/2,107+(j-(len(lines)-1)/2)*31),line,font=font,fill='#142b42',anchor='mm')
            if i<n-1:
                dr.line((x+box+3,107,x+box+25,107),fill='#547089',width=3)
                dr.polygon([(x+box+25,107),(x+box+16,101),(x+box+16,113)],fill='#547089')
    path=Path(f'work/report-figure-{identifier}.png')
    img.save(path)
    return path

raw=Path('work/report-content.txt').read_text(encoding='utf-8-sig').splitlines()
chapters=[]
i=0
while i<len(raw):
    line=raw[i]; i+=1
    if not line.strip(): continue
    if line.startswith('# '):
        k,t=line[2:].split('|',1)
        chapters.append((k,t,[]))
    elif line.startswith('@TABLE'):
        _,num,cap=line.split('|')
        rows=[]
        while i<len(raw) and '|' in raw[i] and not raw[i].startswith(('#','@')):
            rows.append(raw[i].split('|')); i+=1
        chapters[-1][2].append(('table',(num,cap,rows)))
    elif line.startswith('@FIG'):
        _,num,cap,spec=line.split('|')
        chapters[-1][2].append(('fig',(num,cap,diagram(num,spec),width*.97)))
    elif line.startswith('@IMG'):
        _,num,cap=line.split('|')
        path=project/'docs/screenshots/mobile-auth-desktop.png'
        chapters[-1][2].append(('fig',(num,cap+' from an earlier verified web build',path,width*.94)))
    elif line.startswith('##'):
        tag,txt=line.split(' ',1)
        chapters[-1][2].append(p(txt,'h2' if len(tag)==2 else 'h3'))
    else:
        chapters[-1][2].append(p(line,'ref' if line.startswith('[') else 'body'))

styles={}
for k,font,size,leading,align,after in [
 ('body','T',12,17,4,8),('ref','T',11,15,0,10),('h2','TB',14,18,0,8),
 ('h3','TB',12,16,0,7),('front','TB',16,22,1,24),('frontbody','T',12,19,4,14),('chapter','TB',22,27,1,8),
 ('chapnum','TB',18,22,1,14),('cover','TB',18,22,1,16),('center','T',14,19,1,9),
 ('student','TI',14,20,1,3),('boldcenter','TB',16,20,1,7),
 ('caption','TB',11,14,1,7),('cell','T',10.5,14,0,0),('cellhead','TB',10.5,14,0,0),
 ('toc','T',11,14,0,0),('gap','T',1,1,0,0)]:
    styles[k]=ParagraphStyle(k,fontName=font,fontSize=size,leading=leading,alignment=align,spaceAfter=after,splitLongWords=1)

def flow(b):
    k,v=b
    if k=='sign':
        return [],44
    if k=='gap':
        return [],v
    if k=='fig':
        num,cap,path,w=v
        iw,ih=PILImage.open(path).size
        f=Image(str(path),width=w,height=w*ih/iw)
        label=Paragraph(escape(f'Figure {num}  {cap}'),styles['caption'])
        return [f,label], 12
    if k=='table':
        num,cap,rows=v
        ratios=[.26,.31,.43] if len(rows[0])==3 else [.36,.64]
        if num=='3.1': ratios=[.10,.39,.51]
        t=Table([[Paragraph(escape(cell),styles['cellhead' if j==0 else 'cell']) for cell in row] for j,row in enumerate(rows)],colWidths=[width*a for a in ratios])
        t.setStyle(TableStyle([('BACKGROUND',(0,0),(-1,0),colors.HexColor('#e8edf3')),('ROWBACKGROUNDS',(0,1),(-1,-1),[colors.white,colors.HexColor('#f7f9fb')]),('GRID',(0,0),(-1,-1),.35,colors.HexColor('#adb7c2')),('VALIGN',(0,0),(-1,-1),'TOP'),('TOPPADDING',(0,0),(-1,-1),5),('BOTTOMPADDING',(0,0),(-1,-1),5)]))
        return [Paragraph(escape(f'Table {num}  {cap}'),styles['caption']),t],12
    if k=='logo':
        return [Image(str(v),width=69,height=69)],17
    if k=='entry':
        return [],14
    return [Paragraph(escape(v),styles[k])],0

def height(b):
    if b[0]=='entry': return 14
    fs,extra=flow(b)
    return extra+sum(f.wrap(width,800)[1]+getattr(f,'spaceAfter',0) for f in fs)

body=[]
toc=[]
figs=[]
tables=[]
for key,title2,blocks in chapters:
    if key in ('B','C') and sum(map(height,body[-1]))+sum(map(height,blocks))<550:
        page=body.pop()
        page.extend([('gap',20),p(title2,'front')])
    elif key.isdigit() and body and sum(map(height,body[-1])) < 260:
        page=body.pop()
        page.extend([('gap',24),p('CHAPTER '+key,'chapnum'),p(title2,'chapter'),('gap',12)])
    elif key.isdigit():
        page=[p('CHAPTER '+key,'chapnum'),p(title2,'chapter'),('gap',15)]
    else:
        page=[p(title2,'front')]
    toc.append((f'Chapter {key}  {title2.title()}' if key.isdigit() else title2.title(),len(body)+1,False))
    for j,b in enumerate(blocks):
        test=height(b)
        if b[0] in ('h2','h3') and j+1<len(blocks):
            test+=height(blocks[j+1])
        if page and sum(map(height,page))+test>H-top-bottom-12:
            body.append(page)
            page=[]
        page.append(b)
        if b[0]=='h2' and key.isdigit(): toc.append((b[1],len(body)+1,True))
        if b[0]=='fig': figs.append((b[1][0]+'  '+b[1][1],len(body)+1,False))
        if b[0]=='table': tables.append((b[1][0]+'  '+b[1][1],len(body)+1,False))
    if page: body.append(page)

cover=[('gap',16)]+([('logo',logo)] if logo else [])+[('gap',12),p(title.upper(),'cover'),('gap',14),p('Submitted By','center'),*[p(n,'student') for n in names],('gap',19),p('Supervised By','boldcenter'),p('Asim Abdul Qadir','boldcenter'),('gap',12)]
cover.append(('gap',22))
cover += [p('Submitted in partial fulfillment of the requirements for the degree of Bachelor of Science in Information Technology','center'),p('Faculty of Engineering and Computer Science','center'),p('NATIONAL UNIVERSITY OF MODERN LANGUAGES','boldcenter'),p('MULTAN CAMPUS','boldcenter')]
cover += [('gap',max(0,H-top-bottom-sum(map(height,cover))-33)),p('November 2026','boldcenter')]
def front(title,*paras):
    return [('gap',40),p(title,'front'),*[p(x,'frontbody') if isinstance(x,str) else x for x in paras]]
pre=[
cover,
front('ABSTRACT',
'SympCare is an explainable symptom-checking prototype for adults. Existing symptom checkers have been evaluated for condition ranking and triage, with performance varying across tools. This project focuses on a reviewable assessment workflow that records confirmed symptoms and shows why they influenced a model output.',
'Flutter provides the interface, FastAPI connects it to the Python assessment service, and SQLite stores accounts and assessment snapshots. A dictionary-based parser suggests symptom matches from free text for confirmation. The provisional Random Forest uses five classes and 33 binary symptom features. Tree SHAP provides local explanations. The system also includes sourced diet and precaution content, history and PDF reports.',
'Flutter analysis and seven automated tests passed, and the release web build completed. The provisional classifier correctly classified nine held-out unique symptom patterns in one internal split. The small development set, lack of external validation and outstanding native-device checks limit the conclusions to prototype behavior and internal reproducibility.'),
front('CERTIFICATE',p('Dated ____________________','center'),p('Final Approval','boldcenter'),
f'This page is reserved for committee approval of the project report entitled “{title}”, submitted by M Talha Ikram, Malik Yousaf and Alishay Khan in partial fulfillment of the requirements for the BS Information Technology degree.',
('gap',23),p('COMMITTEE','boldcenter'),
('sign','Dr. Abdul Majid Somrro, HoD Computing'),
('sign','Tahira Iqbal, Program Coordinator IT'),
('sign','Anum Munir, FYP Coordinator IT'),
('sign','Asim Abdul Qadir, Supervisor')),
front('DECLARATION',
'By signing below, the group members affirm responsibility for the project and the accuracy of this report. External work and datasets are acknowledged in the references. The group understands that the university applies its academic integrity rules to this submission.',
('gap',20),p('GROUP MEMBERS AND SIGNATURES','boldcenter'),*[('sign',str(i)+'. '+n) for i,n in enumerate(names,1)]),
front('PLAGIARISM CERTIFICATE',
p(title,'boldcenter'),('gap',14),
'This certificate records the supervisor’s review of the project submitted by M Talha Ikram (Roll No. 200), Malik Yousaf (Roll No. 198) and Alishay Khan (Roll No. 178) in partial fulfillment of the requirements for the BS Information Technology degree at the National University of Modern Languages, Multan Campus.',
'The supervisor certifies originality after reviewing the submitted report, its source acknowledgments and the official Turnitin originality report.',
('gap',12),p('Turnitin Originality Report','boldcenter'),
'Report ID ____________________     Processing date ____________________',
'Word count __________________     Similarity index ____________________',
'Internet sources __________     Publications __________     Student papers __________',
('gap',20),('sign','Asim Abdul Qadir, Supervisor'),'Date ____________________'),
front('TURNITIN ORIGINALITY REPORT',
'Insert the official Turnitin originality report or summary issued for this submission.',
'Report ID ____________________    Processed on ____________________',
'Word count ____________________    Similarity index ____________________',
'Internet sources __________   Publications __________   Student papers __________',
'Sources and exclusions ______________________________________________'),
front('ACKNOWLEDGMENT','We thank our supervisor, Asim Abdul Qadir, for guidance on the project scope and feedback on the assessment, guidance and API features. We also acknowledge the Department of Computer Science at NUML for providing the reporting format.'),
]
for off in range(0,len(toc),52):
    pre.append([p('TABLE OF CONTENTS' if off==0 else 'TABLE OF CONTENTS CONTINUED','front')]+[('entry',e) for e in toc[off:off+52]])
pre.append([p('LIST OF FIGURES','front')]+[('entry',e) for e in figs]+[('gap',28),p('LIST OF TABLES','front')]+[('entry',e) for e in tables])
def roman(n):
    r=''
    for value,symbol in [(10,'x'),(9,'ix'),(5,'v'),(4,'iv'),(1,'i')]:
        while n>=value: r+=symbol; n-=value
    return r

pdf=canvas.Canvas(str(out/'SympCare_Final_Report.pdf'),pagesize=A4)
pdf.setTitle(title)
pdf.setAuthor('M Talha Ikram, Malik Yousaf and Alishay Khan')
for idx,page in enumerate(pre+body):
    y=H-top
    for b in page:
        if b[0]=='sign':
            pdf.setFont('T',12)
            pdf.drawString(left,y-14,b[1])
            pdf.line(W-right-125,y-15,W-right,y-15)
            pdf.setFont('TI',10)
            pdf.drawString(W-right-125,y-28,'Signature')
            y-=44
            continue
        if b[0]=='entry':
            label,num,indent=b[1]
            x=left+14*indent
            pdf.setFont('T',11)
            pdf.drawString(x,y-11,label)
            a=x+pdfmetrics.stringWidth(label,'T',11)+5
            if a<W-right-20:
                pdf.saveState()
                pdf.setDash(1,2)
                pdf.setStrokeColor(colors.HexColor('#999999'))
                pdf.line(a,y-12,W-right-17,y-12)
                pdf.restoreState()
            pdf.drawRightString(W-right,y-11,str(num))
            y-=13
            continue
        fs,extra=flow(b)
        for f in fs:
            w,h=f.wrap(width,800)
            x=left+(width-w)/2
            f.drawOn(pdf,x,y-h)
            y-=h+getattr(f,'spaceAfter',0)
        y-=extra
    if idx:
        pdf.setFont('T',11)
        pdf.drawCentredString(W/2,30,roman(idx) if idx<len(pre) else str(idx-len(pre)+1))
    assert y>=bottom-5,(idx,y)
    pdf.showPage()
pdf.save()

doc=Document()
doc.core_properties.title=title
doc.core_properties.author='M Talha Ikram, Malik Yousaf and Alishay Khan'
sec=doc.sections[0]
sec.page_width=Pt(W); sec.page_height=Pt(H)
sec.top_margin=Pt(top); sec.bottom_margin=Pt(bottom)
sec.left_margin=Pt(left); sec.right_margin=Pt(right)
sec.footer_distance=Pt(25)
def footer(s,fmt,start=None):
    s.footer.is_linked_to_previous=False
    pg=OxmlElement('w:pgNumType'); pg.set(qn('w:fmt'),fmt)
    if start: pg.set(qn('w:start'),str(start))
    s._sectPr.append(pg)
    fp=s.footer.paragraphs[0]
    fp.alignment=WD_ALIGN_PARAGRAPH.CENTER
    f=OxmlElement('w:fldSimple'); f.set(qn('w:instr'),'PAGE')
    fp._p.append(f)
for style in ['Normal','Title','Heading 1','Heading 2','Heading 3','Caption']:
    st=doc.styles[style]
    st.font.name='Times New Roman'
    st.font.color.rgb=RGBColor(0,0,0)
def wp(text,k):
    s=styles[k]
    name={'cover':'Title','chapter':'Heading 1','h2':'Heading 2','h3':'Heading 3','caption':'Caption'}.get(k,'Normal')
    par=doc.add_paragraph(style=name)
    rr=par.add_run(text)
    rr.font.size=Pt(s.fontSize); rr.bold=s.fontName=='TB'; rr.italic=s.fontName=='TI'
    pf=par.paragraph_format
    pf.space_before=Pt(0); pf.space_after=Pt(max(0,s.spaceAfter-1))
    pf.line_spacing=Pt(max(s.fontSize+1,s.leading-1))
    pf.keep_with_next=False; pf.widow_control=False
    par.alignment={0:WD_ALIGN_PARAGRAPH.LEFT,1:WD_ALIGN_PARAGRAPH.CENTER,4:WD_ALIGN_PARAGRAPH.JUSTIFY}[s.alignment]
    return par
from docx.enum.section import WD_SECTION_START
for idx,page in enumerate(pre+body):
    if idx in (1,len(pre)):
        new=doc.add_section(WD_SECTION_START.NEW_PAGE)
        footer(new,'lowerRoman' if idx==1 else 'decimal',1)
    elif idx:
        pass
    else:
        pass
    mark=bool(idx and idx not in (1,len(pre)))
    first=True
    for k,v in page:
        if k=='gap':
            par=wp(' ','gap'); par.paragraph_format.line_spacing=Pt(max(1,v)); par.paragraph_format.space_after=Pt(0)
        elif k=='sign':
            par=wp(v+'\t____________________','body')
            par.alignment=WD_ALIGN_PARAGRAPH.LEFT
            par.paragraph_format.tab_stops.add_tab_stop(Pt(width-125))
            par.paragraph_format.space_after=Pt(24)
        elif k=='entry':
            label,num,indent=v
            par=wp(label+'\t'+str(num),'toc')
            par.paragraph_format.left_indent=Pt(14*indent)
            par.paragraph_format.tab_stops.add_tab_stop(Pt(width-14*indent),WD_TAB_ALIGNMENT.RIGHT,WD_TAB_LEADER.DOTS)
        elif k in ('fig','logo'):
            path=v[2] if k=='fig' else v
            par=wp('','center')
            par.paragraph_format.line_spacing=1.0
            par.add_run().add_picture(str(path),width=Pt(v[3] if k=='fig' else 69))
            if k=='fig': wp(f'Figure {v[0]}  {v[1]}','caption')
        elif k=='table':
            num,cap,rows=v
            par=wp(f'Table {num}  {cap}','caption')
            t=doc.add_table(rows=0,cols=len(rows[0]))
            t.style='Table Grid'; t.autofit=False
            ratios=([.10,.39,.51] if num=='3.1' else [.26,.31,.43]) if len(rows[0])==3 else [.36,.64]
            for col,frac in zip(t.columns,ratios): col.width=Pt(width*frac)
            for j,row in enumerate(rows):
                row_cells=t.add_row().cells
                for cell,tx,frac in zip(row_cells,row,ratios):
                    cell.width=Pt(width*frac)
                    cp=cell.paragraphs[0]; cp.paragraph_format.space_after=Pt(4); cp.paragraph_format.space_before=Pt(3)
                    cp.paragraph_format.line_spacing=Pt(14)
                    rr=cp.add_run(tx); rr.bold=j==0; rr.font.size=Pt(10.5)
                    if j%2==0:
                        shade=OxmlElement('w:shd'); shade.set(qn('w:fill'),'E8EDF3' if j==0 else 'F7F9FB')
                        cell._tc.get_or_add_tcPr().append(shade)
        else:
            par=wp(v,k)
        if first and mark: par.paragraph_format.page_break_before=True
        first=False
doc.save(out/'SympCare_Final_Report.docx')
print(f'{len(pre)} front matter pages, {len(body)} numbered pages, {len(figs)} figures, {len(tables)} tables')







