import io, importlib, sys
from pathlib import Path
import pytest
from fastapi import HTTPException
from pydantic import ValidationError
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))

@pytest.fixture
def service(tmp_path,monkeypatch):
    monkeypatch.setenv('SYMPC_DATABASE',str(tmp_path/'unit.sqlite3'))
    import app
    return importlib.reload(app)
def register(a,email='student@example.test'):
    token=a.register(a.Register(email=email,name='Student',password='Example12345!'))['token']
    return token,a.current('Bearer '+token)
def test_credentials_profile_sessions(service):
    a=service; token,u=register(a)
    a.profile(a.Profile(name='Student Two',age=24,gender='Male',medical_history='Fictional'),u)
    assert a.current('Bearer '+token)['age']==24
    with pytest.raises(HTTPException) as e:a.register(a.Register(email=u['email'],name='X',password='Example12345!'))
    assert e.value.status_code==409
    with pytest.raises(HTTPException):a.login(a.Credentials(email=u['email'],password='Invalid12345!'))
    assert a.login(a.Credentials(email=u['email'],password='Example12345!'))['token']
    a.logout(u,'Bearer '+token)
    with pytest.raises(HTTPException):a.current('Bearer '+token)
    with a.db() as d:
        row=d.execute('SELECT password_hash FROM users').fetchone()
        assert 'Example12345!' not in row[0]
def test_predictions_shap_and_report(service):
    a=service; _,u=register(a)
    r=a.assess(a.Assessment(symptoms=['fever','cough','fatigue'],consent=True),u)
    assert (r['mode'] in {'synthetic_demo', 'provisional_dataset'}) and not r['context_used_by_model']
    assert len(r['explanations'])>=10
    assert abs(r['base_value']+sum(e['contribution'] for e in r['explanations'])-r['predictions'][0]['demo_score'])<.001
    assert r['guidance'][0]['source_url'].startswith('https://www.nhs.uk/')
    assert a.report(r['id'],u)==r
    from pypdf import PdfReader
    pdf=a.export(r['id'],u)
    assert pdf.media_type=='application/pdf'
    pages=PdfReader(io.BytesIO(pdf.body)).pages
    text=pages[0].extract_text()
    assert ('SYNTHETIC DEMO' in text) or ('PROVISIONAL DATASET' in text)
    assert len(pages)>=1
def test_user_isolation_and_cascade(service):
    a=service; _,u=register(a); _,other=register(a,'other@example.test')
    r=a.assess(a.Assessment(symptoms=['headache'],consent=True),u)
    assert len(a.history(u))==1 and a.history(other)==[]
    for fn in (a.report,a.export,a.delete):
        with pytest.raises(HTTPException) as e:fn(r['id'],other)
        assert e.value.status_code==404
    a.delete(r['id'],u)
    assert a.history(u)==[]
    with a.db() as d:assert d.execute('SELECT count(*) FROM assessment_symptoms').fetchone()[0]==0
def test_nlp_and_urgent_override(service):
    a=service; _,u=register(a)
    assert a.nlp(a.Text(text='No fever. I have cough and thakan.'),u)['symptoms']==['cough','fatigue']
    r=a.assess(a.Assessment(symptoms=['chest_pain'],consent=True),u)
    assert r['triage']=='urgent' and r['predictions']==[] and r['guidance']==[]
    r=a.assess(a.Assessment(symptoms=['cough'],text='I have chest pain',consent=True),u)
    assert r['triage']=='urgent'
def test_validation_and_consent(service):
    a=service; _,u=register(a)
    for data in ({'severity':6},{'duration_days':-1}):
        with pytest.raises(ValidationError):a.Assessment(**data)
    with pytest.raises(ValidationError):a.Profile(name='X',age=12)
    for data in ({'symptoms':['unknown'],'consent':True},{'symptoms':['cough'],'consent':False},{'symptoms':[],'consent':True}):
        with pytest.raises(HTTPException):a.assess(a.Assessment(**data),u)
def test_migrations_integrity_and_seed_idempotency(service):
    a=service;a.migrate();a.migrate()
    with a.db() as d:
        assert d.execute('SELECT count(*) FROM schema_migrations').fetchone()[0]==len(list((a.ROOT/'database'/'migrations').glob('*.sql')))
        assert d.execute('SELECT count(*) FROM symptoms').fetchone()[0]==len(a.SYMPTOMS)
        assert d.execute('SELECT count(*) FROM guidance').fetchone()[0]==3
        assert d.execute('PRAGMA integrity_check').fetchone()[0]=='ok'
        assert not d.execute('PRAGMA foreign_key_check').fetchall()
        import sqlite3
        with pytest.raises(sqlite3.IntegrityError): d.execute("INSERT INTO assessment_symptoms VALUES('missing','cough')")
def test_session_expiry_and_sql_parameters(service):
    a=service;token,u=register(a)
    with pytest.raises(HTTPException):a.report("' OR 1=1 --",u)
    with a.db() as d:d.execute('UPDATE sessions SET expires_at=0')
    with pytest.raises(HTTPException):a.current('Bearer '+token)
def test_openapi_contract(service):
    a=service;spec=a.app.openapi()
    assert '/assessments/{aid}/report' in spec['paths']
    assert '/me' in spec['paths'] and '/nlp/parse' in spec['paths']
def test_failed_migration_rolls_back_ddl(service,tmp_path,monkeypatch):
    a=service
    path=tmp_path/'database'/'migrations';path.mkdir(parents=True)
    (path/'003_fail.sql').write_text('ALTER TABLE users ADD COLUMN should_rollback TEXT; INSERT INTO no_such_table VALUES(1);')
    monkeypatch.setattr(a,'ROOT',tmp_path)
    import sqlite3
    with pytest.raises(sqlite3.OperationalError):a.migrate()
    with a.db() as d:
        assert 'should_rollback' not in [r['name'] for r in d.execute('PRAGMA table_info(users)')]
        assert d.execute('SELECT count(*) FROM schema_migrations').fetchone()[0]==len(list((Path(__file__).resolve().parents[2]/'database'/'migrations').glob('*.sql')))


