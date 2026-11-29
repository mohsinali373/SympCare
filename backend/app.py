import hashlib, hmac, json, os, secrets, sqlite3, time, uuid
from contextlib import contextmanager
from pathlib import Path
from fastapi import FastAPI, Depends, HTTPException, Header
from pydantic import BaseModel, Field, field_validator
from fastapi.responses import Response
from fastapi.middleware.cors import CORSMiddleware
from nlp import parse_text
from reporting import pdf_report
from provisional import load_active_engine,STATUS
from pipeline import load_config
from firebase_store import configured_store
from rules import load_rules,public_rules,symptom_category,guidance_topics,urgent_symptoms
from personalization import personalized_risk
from explain import plain_summary
from performance import model_performance
import feedback as feedback_store

cloud=configured_store()
RULES=load_rules()
engine=load_active_engine()
SYMPTOMS=engine.catalog

ROOT=Path(__file__).resolve().parents[1]
DB=Path(os.getenv('SYMPC_DATABASE',str(ROOT/'database'/'sympcare.sqlite3')))
SESSION_SECONDS=int(os.getenv('SYMPC_SESSION_SECONDS','21600'))
CORS_ORIGINS=[o.strip() for o in os.getenv('SYMPC_CORS_ORIGINS','http://localhost:8080,http://127.0.0.1:8080').split(',') if o.strip()]
HISTORY_LIMIT=100
GOOGLE_CLIENT_ID=os.getenv('SYMPC_GOOGLE_CLIENT_ID','').strip() or None
GOOGLE_PASSWORD_MARKER='!google'
def verify_google_token(token):
    """Verify a Google ID token's signature, audience and expiry; returns its claims."""
    from google.oauth2 import id_token
    from google.auth.transport import requests as google_requests
    return id_token.verify_oauth2_token(token,google_requests.Request(),GOOGLE_CLIENT_ID)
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
        weights=engine.bundle['severity_weights']
        for key,label,_ in SYMPTOMS:
            c.execute('UPDATE symptoms SET category=?,description=?,severity_weight=? WHERE id=?',(symptom_category(key,RULES),'Self-reported symptom: '+label,weights.get(key),key))
        for g in json.loads((ROOT/'database'/'seeds'/'guidance.json').read_text()):
            c.execute('INSERT OR IGNORE INTO guidance VALUES(?,?,?,?,?,?,?)',(g['id'],g['title'],json.dumps(g['diet']),json.dumps(g['precautions']),g['source'],'Source checked; clinician review pending','2026-11-03'))
        for label,content in engine.bundle['knowledge'].items():
            key=hashlib.sha256(label.encode()).hexdigest()[:16]
            c.execute('INSERT OR REPLACE INTO diseases VALUES(?,?,?,?,?,?,?)',(key,label,content['description'],json.dumps(content['precautions']),engine.bundle['source_url'],STATUS,engine.bundle['model_version']))
        metadata=engine.metadata()
        c.execute('INSERT OR REPLACE INTO model_registry(version,mode,dataset_status,metadata_json) VALUES(?,?,?,?)',(metadata['model_version'],metadata['mode'],STATUS,json.dumps(metadata)))
if cloud is None:migrate()
app=FastAPI(title='SympCare API',version='1.0.0')
app.add_middleware(CORSMiddleware,allow_origins=CORS_ORIGINS,allow_methods=['GET','POST','PUT','DELETE'],allow_headers=['Authorization','Content-Type'])
class Credentials(BaseModel):
    email:str=Field(min_length=5,max_length=254,pattern=r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
    password:str=Field(min_length=10,max_length=128)
class GoogleToken(BaseModel):
    id_token:str=Field(min_length=20,max_length=8192)
class Register(Credentials):
    name:str=Field(min_length=1,max_length=80)
class Assessment(BaseModel):
    symptoms:list[str]=Field(default_factory=list,max_length=128)
    text:str=Field(default='',max_length=2000)
    duration_days:int=Field(default=RULES['duration_limits']['default'],ge=RULES['duration_limits']['min'],le=RULES['duration_limits']['max'])
    severity:int=Field(default=RULES['default_severity'],ge=min(s['value'] for s in RULES['severity_scale']),le=max(s['value'] for s in RULES['severity_scale']))
    consent:bool=False
class Text(BaseModel):
    text:str=Field(max_length=2000)
class Profile(BaseModel):
    name:str=Field(min_length=1,max_length=80)
    age:int|None=Field(default=None,ge=RULES['age_limits']['min'],le=RULES['age_limits']['max'])
    gender:str=Field(default=RULES['default_gender'],max_length=40)
    medical_history:str=Field(default='',max_length=2000)
    @field_validator('gender')
    @classmethod
    def known_gender(cls,value):
        if value not in RULES['gender_options']:raise ValueError('Choose one of: '+', '.join(RULES['gender_options']))
        return value
class Feedback(BaseModel):
    usefulness:int=Field(ge=1,le=5)
    explanation_clarity:int=Field(ge=1,le=5)
    trust:int=Field(ge=1,le=5)
    confirmed_condition:str|None=Field(default=None,max_length=120)
    comment:str=Field(default='',max_length=1000)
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
    now=int(time.time());expires_at=now+SESSION_SECONDS
    with db() as c:
        c.execute('DELETE FROM sessions WHERE expires_at<?',(now,))
        c.execute('INSERT INTO sessions VALUES(?,?,?)',(digest(token),user,expires_at))
    return {'token':token,'expires_in':SESSION_SECONDS,'expires_at':expires_at}
@app.get('/health')
def health(): return {'status':'ok','database':'firebase' if cloud is not None else 'sqlite','firebase_project':cloud.project_id if cloud is not None else None,**model_status()}
@app.get('/rules')
def rules(): return public_rules(RULES)
@app.get('/model')
def model_status():return engine.metadata()|{'storage':'firebase' if cloud is not None else 'sqlite'}
@app.get('/model/performance')
def performance(user=Depends(current)):
    return model_performance(load_config())|{'model_version':engine.bundle['model_version'],'classes':engine.model.classes_.tolist(),'dataset_status':STATUS}
@app.get('/diseases')
def diseases(user=Depends(current)):
    return [{'disease':label,**content,'dataset_status':STATUS,'source_url':engine.bundle['source_url']} for label,content in sorted(engine.bundle['knowledge'].items())]
@app.post('/auth/register',status_code=201)
def register(data:Register):
    if not data.name.strip(): raise HTTPException(422,'Name is required')
    if cloud is not None:return cloud.register(data)
    uid=str(uuid.uuid4())
    try:
        with db() as c: c.execute('INSERT INTO users(id,email,name,password_hash,gender) VALUES(?,?,?,?,?)',(uid,data.email.lower().strip(),data.name.strip(),pw(data.password),RULES['default_gender']))
    except sqlite3.IntegrityError: raise HTTPException(409,'Account already exists')
    return session(uid)
@app.post('/auth/login')
def login(data:Credentials):
    if cloud is not None:return cloud.login(data)
    with db() as c: row=c.execute('SELECT * FROM users WHERE email=?',(data.email.lower().strip(),)).fetchone()
    # Equal password work for missing and Google-only accounts.
    stored=row['password_hash'] if row and ':' in row['password_hash'] else pw('dummy-password')
    if not hmac.compare_digest(pw(data.password,stored.split(':')[0]),stored) or row is None or ':' not in row['password_hash']:
        raise HTTPException(401,'Invalid credentials')
    return session(row['id'])
@app.get('/auth/providers')
def providers(): return {'password':True,'google_client_id':GOOGLE_CLIENT_ID}
@app.post('/auth/google')
def google_login(data:GoogleToken):
    if not GOOGLE_CLIENT_ID: raise HTTPException(503,'Google sign-in is not configured on this server')
    if cloud is not None: raise HTTPException(501,'Google sign-in is available in SQLite mode only')
    try: claims=verify_google_token(data.id_token)
    except ValueError: raise HTTPException(401,'Google sign-in could not be verified')
    if not claims.get('email_verified') or not claims.get('email'): raise HTTPException(401,'Google account email is not verified')
    email=claims['email'].lower().strip();name=(claims.get('name') or email.split('@')[0]).strip()[:80]
    with db() as c:
        row=c.execute('SELECT id FROM users WHERE email=?',(email,)).fetchone()
        if row: uid=row['id']
        else:
            uid=str(uuid.uuid4())
            c.execute('INSERT INTO users(id,email,name,password_hash,gender,auth_provider) VALUES(?,?,?,?,?,?)',(uid,email,name,GOOGLE_PASSWORD_MARKER,RULES['default_gender'],'google'))
    return session(uid)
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
def symptoms(user=Depends(current)):
    weights=engine.bundle['severity_weights']
    return [{'id':s[0],'label':s[1],'category':symptom_category(s[0],RULES),'severity_weight':weights.get(s[0]),'urgent':s[0] in urgent_symptoms(RULES)} for s in SYMPTOMS]
@app.post('/nlp/parse')
def nlp(data:Text,user=Depends(current)): return {'symptoms':parse_text(data.text,SYMPTOMS),'method':'dictionary_with_limited_negation','notice':'Review matches. This parser does not understand all context, negation, languages or medical phrases.'}
def enrich(report,keys,data,user):
    """Add the personalized attention level, guidance and plain-language explanation."""
    report['risk_assessment']=personalized_risk(user,keys,data.severity,data.duration_days,report['triage'],engine.bundle['severity_weights'],RULES)
    report['plain_explanation']=plain_summary(report['predictions'],report['explanations'])
    topics=set() if report['triage']=='urgent' else guidance_topics(keys,RULES)
    report['guidance']=[g for g in guidance(user) if g['id'] in topics]
    report['context_used_by_model']=False
    report['dataset_status']=STATUS
    return report
@app.post('/assessments',status_code=201)
def assess(data:Assessment,user=Depends(current)):
    if not data.consent: raise HTTPException(422,'Consent is required')
    alias_map=engine.bundle.get('aliases',{})
    allowed={s[0] for s in SYMPTOMS} | set(alias_map.keys())
    if set(data.symptoms)-allowed: raise HTTPException(422,'Unknown symptom')
    keys=sorted(set(alias_map.get(k,k) for k in data.symptoms))
    # Text must be explicitly reviewed and selected in UI; never silently add NLP matches.
    if not keys: raise HTTPException(422,'Select at least one symptom')
    report=engine.assess(keys,data.duration_days,data.severity)
    # Conservative un-negated trigger pass; user confirmation never suppresses urgent text.
    urgent_text=urgent_symptoms(RULES) & set(parse_text(data.text,SYMPTOMS))
    if urgent_text:
        report=engine.assess(sorted(urgent_text),data.duration_days,data.severity)
    aid=str(uuid.uuid4())
    report=enrich(report,keys,data,user)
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
    with db() as c: return [dict(r) for r in c.execute(
        "SELECT id,created_at,severity,duration_days,json_extract(report_json,'$.predictions[0].label') AS top_label,"
        "json_extract(report_json,'$.risk_assessment.level') AS risk_level,json_extract(report_json,'$.triage') AS triage "
        'FROM assessments WHERE user_id=? ORDER BY created_at DESC,rowid DESC LIMIT ?',(user['id'],HISTORY_LIMIT))]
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
    if stored['model_version']!=engine.bundle['model_version']:raise HTTPException(409,'LIME requires the same active model as this report')
    try:return engine.lime(stored['symptoms'])
    except RuntimeError as e:raise HTTPException(503,str(e))
@app.get('/assessments/{aid}/feedback')
def get_feedback(aid:str,user=Depends(current)):
    report(aid,user)
    if cloud is not None:return cloud.get_feedback(aid,user)
    with db() as c: return feedback_store.get_feedback(c,aid,user['id'])
@app.put('/assessments/{aid}/feedback')
def put_feedback(aid:str,data:Feedback,user=Depends(current)):
    report(aid,user)
    allowed=set(engine.model.classes_.tolist())
    if data.confirmed_condition is not None and data.confirmed_condition not in allowed:
        raise HTTPException(422,'Confirmed condition must be one of the modelled conditions')
    if cloud is not None:return cloud.save_feedback(aid,data.model_dump(),user)
    with db() as c: return feedback_store.save_feedback(c,aid,user['id'],data.model_dump())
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
