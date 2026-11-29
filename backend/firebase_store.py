"""Firebase-primary provider. No implicit SQLite fallback when configured."""
import json,os
from datetime import datetime,timezone
from urllib.request import Request,urlopen
from urllib.error import HTTPError,URLError
from fastapi import HTTPException

def identity_request(action,payload,api_key):
    req=Request(f'https://identitytoolkit.googleapis.com/v1/accounts:{action}?key={api_key}',
      data=json.dumps(payload).encode(),headers={'Content-Type':'application/json'},method='POST')
    try:
        with urlopen(req,timeout=20) as response:return json.load(response)
    except HTTPError as error:
        try:code=json.load(error).get('error',{}).get('message','')
        except Exception:code=''
        if code=='EMAIL_EXISTS':raise HTTPException(409,'Account already exists')
        if code in {'INVALID_LOGIN_CREDENTIALS','EMAIL_NOT_FOUND','INVALID_PASSWORD','USER_DISABLED'}:raise HTTPException(401,'Invalid credentials')
        raise HTTPException(502,'Firebase Authentication request failed. Check provider configuration.')
    except (URLError,TimeoutError):raise HTTPException(503,'Firebase Authentication is currently unreachable')

class FirebaseStore:
    def __init__(self,project_id,api_key,client=None,auth_module=None,identity=None):
        if not project_id or not api_key:raise ValueError('Firebase mode requires SYMPC_FIREBASE_PROJECT_ID and SYMPC_FIREBASE_WEB_API_KEY. SQLite fallback is not automatic.')
        self.project_id=project_id;self.api_key=api_key
        self.identity=identity or identity_request
        if client is None or auth_module is None:
            try:
                import firebase_admin
                from firebase_admin import auth,firestore
            except ImportError:raise RuntimeError('Install backend/requirements-firebase.txt before enabling Firebase mode')
            # Application Default Credentials, including GOOGLE_APPLICATION_CREDENTIALS,
            # belong outside source control. No private key enters Flutter.
            try:application=firebase_admin.get_app('sympcare')
            except ValueError:application=firebase_admin.initialize_app(options={'projectId':project_id},name='sympcare')
            if application.project_id!=project_id:raise ValueError('Firebase application project differs from configured project. Restart with the correct authorized project.')
            self.client=firestore.client(app=application);self.auth=auth;self.application=application
        else:self.client=client;self.auth=auth_module;self.application=None
    def _auth(self,method,*args,**kwargs):
        if self.application is not None:kwargs['app']=self.application
        return getattr(self.auth,method)(*args,**kwargs)
    def user_doc(self,uid):return self.client.collection('users').document(uid)
    def reports(self,uid):return self.user_doc(uid).collection('assessments')
    def register(self,data):
        response=self.identity('signUp',{'email':data.email.strip().lower(),'password':data.password,'returnSecureToken':True},self.api_key)
        uid=response['localId']
        try:self.user_doc(uid).set({'name':data.name.strip(),'email':data.email.strip().lower(),'age':None,'gender':'Prefer not to say','medical_history':'','created_at':datetime.now(timezone.utc).isoformat()})
        except Exception:
            # Compensate for a failed profile write; do not leave a half-created account.
            self._auth('delete_user',uid)
            raise HTTPException(503,'Account setup could not be completed. Please retry.')
        return {'token':response['idToken'],'expires_in':int(response['expiresIn'])}
    def login(self,data):
        r=self.identity('signInWithPassword',{'email':data.email.strip().lower(),'password':data.password,'returnSecureToken':True},self.api_key)
        return {'token':r['idToken'],'expires_in':int(r['expiresIn'])}
    def current(self,authorization):
        if not authorization.startswith('Bearer '):raise HTTPException(401,'Please sign in again')
        try:decoded=self._auth('verify_id_token',authorization[7:],check_revoked=True)
        except Exception:raise HTTPException(401,'Please sign in again')
        snap=self.user_doc(decoded['uid']).get()
        if not snap.exists:raise HTTPException(409,'Firebase account profile is missing; contact the project administrator')
        return {'id':decoded['uid'],**{k:v for k,v in snap.to_dict().items() if k in {'name','email','age','gender','medical_history'}}}
    def logout(self,user):
        self._auth('revoke_refresh_tokens',user['id'])
        return {'ok':True,'notice':'Firebase sessions for this account were revoked'}
    def profile(self,data,user):
        self.user_doc(user['id']).update(data.model_dump()|{'name':data.name.strip()})
        return {'ok':True}
    def save_report(self,report,user):
        context={k:user[k] for k in ['age','gender','medical_history']}
        self.reports(user['id']).document(report['id']).create({'created_at':datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M:%S'),
          'severity':report['severity'],'duration_days':report['duration_days'],'report':report,'context':context})
    def history(self,user):
        # Firestore single-field descending index is normally automatic.
        docs=self.reports(user['id']).order_by('created_at',direction='DESCENDING').limit(100).stream()
        rows=[]
        for s in docs:
            data=s.to_dict();report=data.get('report',{})
            predictions=report.get('predictions') or [{}]
            rows.append({'id':s.id,**{k:data[k] for k in ['created_at','severity','duration_days']},
              'top_label':predictions[0].get('label'),'risk_level':(report.get('risk_assessment') or {}).get('level'),'triage':report.get('triage')})
        return rows
    def report(self,aid,user):
        snap=self.reports(user['id']).document(aid).get()
        if not snap.exists:raise HTTPException(404,'Report not found')
        return snap.to_dict()['report']
    def delete(self,aid,user):
        doc=self.reports(user['id']).document(aid)
        if not doc.get().exists:raise HTTPException(404,'Report not found')
        doc.delete()
    def save_feedback(self,aid,data,user):
        doc=self.reports(user['id']).document(aid).collection('feedback').document('response')
        doc.set(data|{'updated_at':datetime.now(timezone.utc).strftime('%Y-%m-%d %H:%M:%S')})
        return doc.get().to_dict()
    def get_feedback(self,aid,user):
        snap=self.reports(user['id']).document(aid).collection('feedback').document('response').get()
        return snap.to_dict() if snap.exists else None
    def guidance(self):return [d.to_dict()|{'id':d.id} for d in self.client.collection('guidance').stream()]
    def seed(self,symptoms,guidance,diseases=()):
        # Admin-only explicit command. Catalog documents have stable IDs.
        for item in symptoms:self.client.collection('symptoms').document(item['id']).set(item)
        for item in guidance:self.client.collection('guidance').document(item['id']).set(item)
        for item in diseases:
            import hashlib
            key=hashlib.sha256(item['disease'].encode()).hexdigest()[:16]
            self.client.collection('diseases').document(key).set(item)

def configured_store():
    mode=os.getenv('SYMPC_STORAGE','sqlite').lower()
    if mode not in {'sqlite','firebase'}:raise ValueError('SYMPC_STORAGE must be sqlite or firebase')
    return FirebaseStore(os.getenv('SYMPC_FIREBASE_PROJECT_ID'),os.getenv('SYMPC_FIREBASE_WEB_API_KEY')) if mode=='firebase' else None
