import importlib
import io
import sys
from pathlib import Path
import pytest
import os
from fastapi.testclient import TestClient
pytestmark = pytest.mark.skipif(os.getenv('RUN_HTTP_TESTS')!='1',reason='Set RUN_HTTP_TESTS=1 on a host that permits asyncio loopback sockets')

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
@pytest.fixture()
def service(tmp_path, monkeypatch):
    from preflight import check_loopback
    probe=check_loopback()
    if not probe['ok']:
        pytest.fail('HTTP runtime preflight failed: '+probe['detail']+'. '+probe['action'],pytrace=False)
    monkeypatch.setenv('SYMPC_DATABASE',str(tmp_path/'test.sqlite3'))
    import app
    app=importlib.reload(app)
    return app,TestClient(app.app)
def account(client,email='student@example.test'):
    r=client.post('/auth/register',json={'name':'Student','email':email,'password':'Example12345!'})
    assert r.status_code==201,r.text
    return {'Authorization':'Bearer '+r.json()['token']}
def test_auth_profile_logout(service):
    app,c=service
    assert c.get('/me').status_code==401
    h=account(c)
    assert c.post('/auth/register',json={'name':'X','email':'student@example.test','password':'Example12345!'}).status_code==409
    assert c.post('/auth/login',json={'email':'student@example.test','password':'Wrong12345!'}).status_code==401
    assert c.put('/me',headers=h,json={'name':'New Name','age':22,'gender':'Male','medical_history':'Fictional history'}).status_code==200
    assert c.get('/me',headers=h).json()['age']==22
    assert c.put('/me',headers=h,json={'name':'X','age':12}).status_code==422
    assert c.post('/auth/logout',headers=h).status_code==200
    assert c.get('/me',headers=h).status_code==401
    with app.db() as d:
        row=d.execute('SELECT password_hash FROM users').fetchone()
        assert 'Example12345!' not in row[0]
def test_assessment_xai_pdf_isolation_and_delete(service):
    app,c=service; h=account(c)
    payload={'symptoms':['fever','cough','fatigue'],'duration_days':2,'severity':2,'consent':True}
    r=c.post('/assessments',headers=h,json=payload)
    assert r.status_code==201,r.text
    result=r.json(); aid=result['id']
    assert result['mode'] in {'synthetic_demo', 'provisional_dataset'}
    assert result['context_used_by_model'] is False
    assert len(result['explanations']) >= 10
    # Tree SHAP contributions reconstruct the winning model probability.
    assert abs(result['base_value']+sum(e['contribution'] for e in result['explanations'])-result['predictions'][0]['demo_score'])<.001
    assert result['guidance'][0]['source_url'].startswith('https://www.nhs.uk/')
    assert len(c.get('/assessments',headers=h).json())==1
    pdf=c.get(f'/assessments/{aid}/report',headers=h)
    assert pdf.status_code==200 and pdf.content.startswith(b'%PDF-1.4')
    from pypdf import PdfReader
    text=PdfReader(io.BytesIO(pdf.content)).pages[0].extract_text()
    assert ('SYNTHETIC DEMO' in text) or ('PROVISIONAL DATASET' in text)
    other=account(c,'other@example.test')
    assert c.get(f'/assessments/{aid}',headers=other).status_code==404
    assert c.get(f'/assessments/{aid}/report',headers=other).status_code==404
    assert c.delete(f'/assessments/{aid}',headers=other).status_code==404
    assert c.delete(f'/assessments/{aid}',headers=h).status_code==204
    with app.db() as d: assert d.execute('SELECT count(*) FROM assessment_symptoms').fetchone()[0]==0
def test_validation_emergency_and_nlp(service):
    _,c=service; h=account(c)
    assert c.post('/assessments',headers=h,json={'symptoms':['unknown'],'consent':True}).status_code==422
    assert c.post('/assessments',headers=h,json={'symptoms':['cough'],'consent':False}).status_code==422
    assert c.post('/assessments',headers=h,json={'symptoms':[],'consent':True}).status_code==422
    assert c.post('/assessments',headers=h,json={'symptoms':['fever'],'duration_days':-1,'consent':True}).status_code==422
    r=c.post('/assessments',headers=h,json={'symptoms':['chest_pain'],'consent':True}).json()
    assert r['triage']=='urgent' and r['predictions']==[] and r['guidance']==[]
    r=c.post('/assessments',headers=h,json={'symptoms':['cough'],'text':'I have chest pain','consent':True}).json()
    assert r['triage']=='urgent'
    found=c.post('/nlp/parse',headers=h,json={'text':'No fever. I have cough and thakan.'}).json()
    assert found['symptoms']==['cough','fatigue']
def test_migrations_idempotent_and_foreign_keys(service):
    app,c=service
    app.migrate(); app.migrate()
    with app.db() as d:
        assert d.execute('SELECT count(*) FROM schema_migrations').fetchone()[0]==len(list((app.ROOT/'database'/'migrations').glob('*.sql')))
        assert d.execute('SELECT count(*) FROM symptoms').fetchone()[0]==len(app.SYMPTOMS)
        assert d.execute('SELECT count(*) FROM guidance').fetchone()[0]==3
        assert d.execute('PRAGMA integrity_check').fetchone()[0]=='ok'
        assert not d.execute('PRAGMA foreign_key_check').fetchall()
def test_session_expiry_and_injection(service):
    app,c=service; h=account(c)
    assert c.get("/assessments/' OR 1=1 --",headers=h).status_code==404
    with app.db() as d: d.execute('UPDATE sessions SET expires_at=0')
    assert c.get('/assessments',headers=h).status_code==401


