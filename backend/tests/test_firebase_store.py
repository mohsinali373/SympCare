"""Provider contract tests with a local fake store, not live Firebase verification."""
from copy import deepcopy
from types import SimpleNamespace
import pytest
from fastapi import HTTPException
from firebase_store import FirebaseStore,configured_store

class Snapshot:
    def __init__(self,path,records):self.id=path.split('/')[-1];self.value=deepcopy(records.get(path));self.exists=path in records
    def to_dict(self):return self.value
class Document:
    def __init__(self,path,records):self.path=path;self.records=records
    def set(self,data):self.records[self.path]=deepcopy(data)
    def update(self,data):self.records[self.path].update(deepcopy(data))
    def create(self,data):
        assert self.path not in self.records;self.set(data)
    def get(self):return Snapshot(self.path,self.records)
    def delete(self):self.records.pop(self.path,None)
    def collection(self,key):return Collection(self.path+'/'+key,self.records)
class Collection:
    def __init__(self,path,records):self.path=path;self.records=records
    def document(self,key):return Document(self.path+'/'+key,self.records)
    def order_by(self,*args,**kwargs):return self
    def limit(self,n):return self
    def stream(self):return [Snapshot(k,self.records) for k in self.records if k.startswith(self.path+'/') and len(k.split('/'))==len(self.path.split('/'))+1]
class Client:
    def __init__(self):self.records={}
    def collection(self,key):return Collection(key,self.records)
class Auth:
    revoked=False
    def verify_id_token(self,token,check_revoked=False):
        assert check_revoked
        if token!='valid-token' or self.revoked:raise ValueError('Expired')
        return {'uid':'user-a'}
    def revoke_refresh_tokens(self,uid):assert uid=='user-a';self.revoked=True
    def delete_user(self,uid):pass
@pytest.fixture
def store():
    def identity(action,payload,key):
        assert key=='test-api-key' and 'password' in payload
        return {'localId':'user-a','idToken':'valid-token','expiresIn':'3600'}
    return FirebaseStore('test-project','test-api-key',Client(),Auth(),identity)
def test_firebase_auth_profile_and_revocation(store):
    data=SimpleNamespace(name='Student',email='student@example.test',password='Test123456!')
    assert store.register(data)['expires_in']==3600
    assert store.login(data)['token']=='valid-token'
    user=store.current('Bearer valid-token');assert user['name']=='Student'
    assert 'password' not in str(store.client.records)
    store.logout(user)
    with pytest.raises(HTTPException) as e:store.current('Bearer valid-token')
    assert e.value.status_code==401
def test_firebase_user_isolation_history_and_delete(store):
    user={'id':'user-a','age':22,'gender':'Male','medical_history':''}
    r={'id':'report-a','severity':2,'duration_days':1,'notice':'Fixture only'}
    store.save_report(r,user)
    assert store.report('report-a',user)==r and len(store.history(user))==1
    other=user|{'id':'user-b'}
    assert store.history(other)==[]
    with pytest.raises(HTTPException):store.report('report-a',other)
    with pytest.raises(HTTPException):store.delete('report-a',other)
    store.delete('report-a',user);assert store.history(user)==[]
def test_firebase_missing_configuration_fails_closed(monkeypatch):
    monkeypatch.setenv('SYMPC_STORAGE','firebase')
    monkeypatch.delenv('SYMPC_FIREBASE_PROJECT_ID',raising=False)
    monkeypatch.delenv('SYMPC_FIREBASE_WEB_API_KEY',raising=False)
    with pytest.raises(ValueError,match='fallback is not automatic'):configured_store()
def test_cloud_routing_keeps_sqlite_out_of_patient_operations(store,monkeypatch):
    import app
    monkeypatch.setattr(app,'cloud',store)
    def forbidden():raise AssertionError('SQLite must not be accessed for Firebase patient operations')
    monkeypatch.setattr(app,'db',forbidden)
    auth=app.register(app.Register(name='Student',email='student@example.test',password='Test123456!'))
    user=app.current('Bearer '+auth['token'])
    result=app.assess(app.Assessment(symptoms=['cough'],consent=True),user)
    assert app.health()['database']=='firebase'
    assert app.report(result['id'],user)==result
    assert len(app.history(user))==1
    app.delete(result['id'],user);assert app.history(user)==[]
