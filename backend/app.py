import hashlib, hmac, json, os, secrets, sqlite3, time, uuid
from contextlib import contextmanager
from pathlib import Path
from fastapi import FastAPI, Depends, HTTPException, Header
from pydantic import BaseModel, Field
from fastapi.responses import Response
from fastapi.middleware.cors import CORSMiddleware
from engine import DemoEngine, SYMPTOMS, parse_text
from reporting import pdf_report
from context_rules import describe_context
from provisional import load_active_engine,STATUS
from firebase_store import configured_store

cloud=configured_store()

engine=load_active_engine() or DemoEngine()
if hasattr(engine,'catalog'): SYMPTOMS=engine.catalog

ROOT=Path(__file__).resolve().parents[1]
DB=Path(os.getenv('SYMPC_DATABASE',str(ROOT/'database'/'sympcare.sqlite3')))
def category(key):
    if key in {'chest_pain','breathlessness','cough'}:return 'Breathing & chest'
    if key in {'nausea','diarrhea','diarrhoea','vomiting','acidity','stomach_pain','abdominal_pain'}:return 'Digestive'
    if key in {'headache','runny_nose','sore_throat','throat_irritation','continuous_sneezing'}:return 'Head & throat'
    return 'General'
@contextmanager
def db():
    c=sqlite3.connect(DB,timeout=15); c.row_factory=sqlite3.Row
    c.execute('PRAGMA foreign_keys=ON')
    try:
        yield c
        c.commit()
    except Exception:
        c.rollback(); raise
    finally: c.close()
def migrate():
    DB.parent.mkdir(parents=True,exist_ok=True)
    with db() as c:
        c.execute('PRAGMA journal_mode=WAL')
        c.execute('CREATE TABLE IF NOT EXISTS schema_migrations(version TEXT PRIMARY KEY)')
        c.execute('BEGIN IMMEDIATE')
        for p in sorted((ROOT/'database'/'migrations').glob('*.sql')):
            if not c.execute('SELECT 1 FROM schema_migrations WHERE version=?',(p.name,)).fetchone():
                # Individual statements stay in one transaction; no executescript implicit commit.
                for sql in p.read_text().split(';'):
                    if sql.strip(): c.execute(sql)
                c.execute('INSERT INTO schema_migrations VALUES(?)',(p.name,))
        c.executemany('INSERT OR IGNORE INTO symptoms(id,label,aliases) VALUES(?,?,?)',SYMPTOMS)
        weights=engine.bundle['severity_weights'] if hasattr(engine,'bundle') else {}
        for key,label,_ in SYMPTOMS:
            c.execute('UPDATE symptoms SET category=?,description=?,severity_weight=? WHERE id=?',(category(key),'Self-reported symptom: '+label,weights.get(key),key))
        for g in json.loads((ROOT/'database'/'seeds'/'guidance.json').read_text()):
            c.execute('INSERT OR IGNORE INTO guidance VALUES(?,?,?,?,?,?,?)',(g['id'],g['title'],json.dumps(g['diet']),json.dumps(g['precautions']),g['source'],'Source checked; clinician review pending','2026-11-03'))
        if hasattr(engine,'bundle'):
            for label,content in engine.bundle['knowledge'].items():
                key=hashlib.sha256(label.encode()).hexdigest()[:16]
                c.execute('INSERT OR REPLACE INTO diseases VALUES(?,?,?,?,?,?,?)',(key,label,content['description'],json.dumps(content['precautions']),engine.bundle['source_url'],STATUS,engine.bundle['model_version']))
            metadata=engine.metadata()
            c.execute('INSERT OR REPLACE INTO model_registry(version,mode,dataset_status,metadata_json) VALUES(?,?,?,?)',(metadata['model_version'],metadata['mode'],STATUS,json.dumps(metadata)))
if cloud is None:migrate()
app=FastAPI(title='SympCare Educational API',version='0.1.0')
app.add_middleware(CORSMiddleware,allow_origins=['http://localhost:8080','http://127.0.0.1:8080'],allow_methods=['GET','POST','PUT','DELETE'],allow_headers=['Authorization','Content-Type'])
class Credentials(BaseModel):
    email:str=Field(min_length=5,max_length=254,pattern=r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
    password:str=Field(min_length=10,max_length=128)
class Register(Credentials):
    name:str=Field(min_length=1,max_length=80)
class Assessment(BaseModel):
    symptoms:list[str]=Field(default_factory=list,max_length=128)
    text:str=Field(default='',max_length=2000)
    duration_days:int=Field(default=1,ge=0,le=365)
    severity:int=Field(default=2,ge=1,le=5)
    consent:bool=False
class Text(BaseModel):
    text:str=Field(max_length=2000)
class Profile(BaseModel):
    name:str=Field(min_length=1,max_length=80)
    age:int|None=Field(default=None,ge=18,le=120)
    gender:str=Field(default='Prefer not to say',max_length=40)
    medical_history:str=Field(default='',max_length=2000)
def pw(value,salt=None):
    salt=salt or secrets.token_hex(16)
    return salt+':'+hashlib.pbkdf2_hmac('sha256',value.encode(),bytes.fromhex(salt),310000).hex()
def digest(s): return hashlib.sha256(s.encode()).hexdigest()
def current(authorization:str=Header(default='')):
    if cloud is not None:return cloud.current(authorization)
    token=authorization.removeprefix('Bearer ')
    with db() as c:
        row=c.execute('SELECT u.id,u.email,u.name,u.age,u.gender,u.medical_history FROM users u JOIN sessions s ON u.id=s.user_id WHERE s.token_hash=? AND s.expires_at>?',(digest(token),int(time.time()))).fetchone()
    if row is None: raise HTTPException(401,'Please sign in again')
    return dict(row)
def session(user):
    token=secrets.token_urlsafe(32)
    with db() as c:
        c.execute('DELETE FROM sessions WHERE expires_at<?',(int(time.time()),))
        c.execute('INSERT INTO sessions VALUES(?,?,?)',(digest(token),user,int(time.time())+28800))
    return {'token':token,'expires_in':28800}
@app.get('/health')
def health(): return {'status':'ok','database':'firebase' if cloud is not None else 'sqlite','firebase_project':cloud.project_id if cloud is not None else None,**model_status()}
@app.get('/model')
def model_status():
    if hasattr(engine,'metadata'):return engine.metadata()|{'storage':'firebase' if cloud is not None else 'sqlite'}
    return {'mode':'synthetic_demo','model_version':'rf-synthetic-v1','trained':False,'dataset_status':STATUS,'clinical_validation':False,
      'storage':'firebase' if cloud is not None else 'sqlite',
      'notice':'Provisional Kaggle model not trained. Synthetic fallback is active and is not the requested dataset model.'}
@app.get('/diseases')
def diseases(user=Depends(current)):
    if not hasattr(engine,'bundle'):return []
    return [{'disease':label,**content,'dataset_status':STATUS,'source_url':engine.bundle['source_url']} for label,content in sorted(engine.bundle['knowledge'].items())]
@app.post('/auth/register',status_code=201)
def register(data:Register):
    if not data.name.strip(): raise HTTPException(422,'Name is required')
    if cloud is not None:return cloud.register(data)
    uid=str(uuid.uuid4())
    try:
        with db() as c: c.execute('INSERT INTO users(id,email,name,password_hash) VALUES(?,?,?,?)',(uid,data.email.lower().strip(),data.name.strip(),pw(data.password)))
    except sqlite3.IntegrityError: raise HTTPException(409,'Account already exists')
    return session(uid)
@app.post('/auth/login')
def login(data:Credentials):
    if cloud is not None:return cloud.login(data)
    with db() as c: row=c.execute('SELECT * FROM users WHERE email=?',(data.email.lower().strip(),)).fetchone()
    # Equal password work for missing accounts.
    stored=row['password_hash'] if row else pw('dummy-password')
    if not hmac.compare_digest(pw(data.password,stored.split(':')[0]),stored) or row is None: raise HTTPException(401,'Invalid credentials')
    return session(row['id'])
@app.post('/auth/logout')
def logout(user=Depends(current),authorization:str=Header()):
    if cloud is not None:return cloud.logout(user)
    with db() as c: c.execute('DELETE FROM sessions WHERE token_hash=?',(digest(authorization.removeprefix('Bearer ')),))
    return {'ok':True}
@app.get('/me')
def me(user=Depends(current)): return user
@app.put('/me')
def profile(data:Profile,user=Depends(current)):
    if not data.name.strip(): raise HTTPException(422,'Name is required')
    if cloud is not None:return cloud.profile(data,user)
    with db() as c: c.execute('UPDATE users SET name=?,age=?,gender=?,medical_history=? WHERE id=?',(data.name.strip(),data.age,data.gender,data.medical_history,user['id']))
    return {'ok':True}
@app.get('/guidance')
def guidance(user=Depends(current)):
    if cloud is not None:return cloud.guidance()
    with db() as c:
        return [{'id':r['id'],'title':r['title'],'diet':json.loads(r['diet_json']),'precautions':json.loads(r['precautions_json']),'source_url':r['source_url'],'review_status':r['review_status']} for r in c.execute('SELECT * FROM guidance ORDER BY id')]
@app.get('/symptoms')
def symptoms(user=Depends(current)): return [{'id':s[0],'label':s[1],'category':category(s[0])} for s in SYMPTOMS]
@app.post('/nlp/parse')
def nlp(data:Text,user=Depends(current)): return {'symptoms':parse_text(data.text,SYMPTOMS),'method':'dictionary_with_limited_negation','notice':'Review matches. This parser does not understand all context, negation, languages or medical phrases.'}
@app.post('/assessments',status_code=201)
def assess(data:Assessment,user=Depends(current)):
    if not data.consent: raise HTTPException(422,'Consent is required')
    alias_map=engine.bundle.get('aliases',{}) if hasattr(engine,'bundle') else {}
    allowed={s[0] for s in SYMPTOMS} | set(alias_map.keys())
    if set(data.symptoms)-allowed: raise HTTPException(422,'Unknown symptom')
    keys=sorted(set(alias_map.get(k,k) for k in data.symptoms))
    # Text must be explicitly reviewed and selected in UI; never silently add NLP matches.
    if not keys: raise HTTPException(422,'Select at least one symptom')
    report=engine.assess(keys,data.duration_days,data.severity)
    # Conservative un-negated trigger pass; user confirmation never suppresses urgent text.
    if {'chest_pain','breathlessness'} & set(parse_text(data.text,SYMPTOMS)):
        report=engine.assess(['chest_pain'],data.duration_days,data.severity)
    aid=str(uuid.uuid4())
    report['guidance']=[] if report['triage']=='urgent' else [g for g in guidance(user) if g['id'] in ({'respiratory'} if set(keys)&{'cough','runny_nose','sore_throat'} else set()) | ({'digestive'} if set(keys)&{'diarrhea','diarrhoea','nausea'} else set()) | ({'headache'} if 'headache' in keys else set())]
    report['context_used_by_model']=False
    report['context_notice']=describe_context(user,data.severity,data.duration_days,report['triage'])
    report['dataset_status']=STATUS
    report.update(id=aid,symptoms=keys,duration_days=data.duration_days,severity=data.severity)
    if cloud is not None:
        cloud.save_report(report,user)
        return report
    with db() as c:
        c.execute('INSERT INTO assessments(id,user_id,duration_days,severity,report_json) VALUES(?,?,?,?,?)',(aid,user['id'],data.duration_days,data.severity,json.dumps(report)))
        c.executemany('INSERT INTO assessment_symptoms VALUES(?,?)',[(aid,k) for k in keys])
        c.execute('UPDATE assessments SET context_json=? WHERE id=?',(json.dumps({k:user[k] for k in ['age','gender','medical_history']}),aid))
    return report
@app.get('/assessments')
def history(user=Depends(current)):
    if cloud is not None:return cloud.history(user)
    with db() as c: return [dict(r) for r in c.execute('SELECT id,created_at,severity,duration_days FROM assessments WHERE user_id=? ORDER BY created_at DESC,rowid DESC LIMIT 100',(user['id'],))]
@app.get('/assessments/{aid}')
def report(aid:str,user=Depends(current)):
    if cloud is not None:return cloud.report(aid,user)
    with db() as c: row=c.execute('SELECT report_json FROM assessments WHERE id=? AND user_id=?',(aid,user['id'])).fetchone()
    if row is None: raise HTTPException(404,'Report not found')
    return json.loads(row[0])
@app.get('/assessments/{aid}/lime')
def lime_report(aid:str,user=Depends(current)):
    stored=report(aid,user)
    if stored['triage']=='urgent' or not stored['predictions']:raise HTTPException(409,'No classifier explanation for this assessment')
    if not hasattr(engine,'lime') or stored['model_version']!=engine.bundle['model_version']:raise HTTPException(409,'LIME requires the same active provisional model as this report')
    try:return engine.lime(stored['symptoms'])
    except RuntimeError as e:raise HTTPException(503,str(e))
@app.get('/assessments/{aid}/report')
def export(aid:str,user=Depends(current)):
    stored=report(aid,user)
    try:
        local=lime_report(aid,user)
    except HTTPException as error:
        if error.status_code not in (409,503): raise
        local=None
    return Response(pdf_report(stored,local),media_type='application/pdf',headers={'Content-Disposition':f'attachment; filename="sympcare-{uuid.UUID(aid)}.pdf"','Cache-Control':'no-store'})
@app.delete('/assessments/{aid}',status_code=204)
def delete(aid:str,user=Depends(current)):
    if cloud is not None:return cloud.delete(aid,user)
    with db() as c:
        if c.execute('DELETE FROM assessments WHERE id=? AND user_id=?',(aid,user['id'])).rowcount==0: raise HTTPException(404,'Report not found')


