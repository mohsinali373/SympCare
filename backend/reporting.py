"""Small dependency-free paginated PDF export; no external resources fetched."""
import textwrap
def weight_bar(value, scale):
    count=round(12*abs(value)/scale) if scale else 0
    return ('+' if value>=0 else '-')*count

def pdf_report(report, lime=None):
    provisional=report.get('mode')=='provisional_dataset'
    lines=['SympCare | Educational assessment report', 'NOT A DIAGNOSIS - '+('PROVISIONAL DATASET' if provisional else 'SYNTHETIC DEMO'),
      report.get('dataset_status','Provisional dataset - pending supervisor approval'),
      'Assessment: '+report['id'], 'Model: '+report['model_version'],
      'Symptoms: '+', '.join(report['symptoms']),
      'Severity: '+str(report['severity'])+'/5; duration: '+str(report['duration_days'])+' days',
      report['notice'], report['message']]
    risk=report.get('risk_assessment')
    if risk:
        lines+=['','Personalized attention level: '+risk['level']+f" ({risk['points']} points)",risk['advice']]
        lines+=[f"- {f['factor']}: +{f['points']} ({f['detail']})" for f in risk['factors']]
        lines+=[risk['method'],risk['review_status']]
    lines+=['','Uncalibrated model scores (not clinical risk):']
    for p in report['predictions']: lines.append(f"{p['label']}: {p['demo_score']:.1%}")
    if report.get('plain_explanation'):
        lines+=['','In plain words:',*report['plain_explanation']]
    lines+=['','Tree SHAP contributions (association, not causation):']
    shap_scale=max((abs(e['contribution']) for e in report['explanations']),default=0)
    for e in report['explanations']:
        lines.append(f"{e['symptom']} ({'present' if e['present'] else 'absent'}): {e['contribution']:+.5f} {weight_bar(e['contribution'],shap_scale)}")
    if lime:
        lines+=['', 'LIME local approximation for '+lime['class'],lime['notice']]
        lime_scale=max((abs(value) for _,value in lime['factors']),default=0)
        for label,value in lime['factors']:
            lines.append(f'{label}: {value:+.5f} {weight_bar(value,lime_scale)}')
    lines+=['','General information - not personalized medical advice:']
    for g in report.get('guidance',[]):
        lines += [g['title'],*g['diet'],*g['precautions'],'Source: '+g['source_url'],g['review_status']]
    for item in report.get('dataset_knowledge',[]):
        lines += ['',item['disease'],item['description'],'Unreviewed dataset precaution notes:',*item['precautions'],item['review_status'],'Source: '+item['source_url']]
    lines+=['','Clinical validation and clinician content review are pending.']
    wrapped=[s for line in lines for s in (textwrap.wrap(line,90) or [''])]
    pages=[wrapped[i:i+48] for i in range(0,len(wrapped),48)]
    objects=[b'', b'', b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>']
    page_ids=[]
    for page in pages:
        page_id=len(objects)+1; stream_id=page_id+1; page_ids.append(page_id)
        objects.append(f'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 3 0 R >> >> /Contents {stream_id} 0 R >>'.encode())
        def escape(s): return s.replace('\\','\\\\').replace('(','\\(').replace(')','\\)')
        content=('BT /F1 10 Tf 14 TL 40 750 Td\n'+'\n'.join('('+escape(s)+') Tj T*' for s in page)+'\nET').encode('latin-1','replace')
        objects.append(f'<< /Length {len(content)} >>\nstream\n'.encode()+content+b'\nendstream')
    objects[0]=b'<< /Type /Catalog /Pages 2 0 R >>'
    objects[1]=f"<< /Type /Pages /Count {len(page_ids)} /Kids [{' '.join(str(p)+' 0 R' for p in page_ids)}] >>".encode()
    out=bytearray(b'%PDF-1.4\n'); offsets=[0]
    for i,obj in enumerate(objects,1):
        offsets.append(len(out)); out+=f'{i} 0 obj\n'.encode()+obj+b'\nendobj\n'
    start=len(out); out+=f'xref\n0 {len(objects)+1}\n0000000000 65535 f \n'.encode()
    for pos in offsets[1:]: out+=f'{pos:010d} 00000 n \n'.encode()
    out+=f'trailer << /Size {len(objects)+1} /Root 1 0 R >>\nstartxref\n{start}\n%%EOF'.encode()
    return bytes(out)



