"""Google sign-in: verification is mocked; no network call to Google."""
import importlib
import sys
from pathlib import Path

import pytest
from fastapi import HTTPException

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

TOKEN = 'header.payload.signature-for-tests'


@pytest.fixture
def service(tmp_path, monkeypatch):
    monkeypatch.setenv('SYMPC_DATABASE', str(tmp_path / 'google.sqlite3'))
    monkeypatch.setenv('SYMPC_GOOGLE_CLIENT_ID', 'test-client.apps.googleusercontent.com')
    import app
    return importlib.reload(app)


def claims(**overrides):
    return {'email': 'Google.User@example.test', 'email_verified': True, 'name': 'Google User'} | overrides


def test_providers_reports_configured_client(service):
    assert service.providers()['google_client_id'] == 'test-client.apps.googleusercontent.com'


def test_google_sign_in_creates_account_and_session(service, monkeypatch):
    a = service
    monkeypatch.setattr(a, 'verify_google_token', lambda token: claims())
    token = a.google_login(a.GoogleToken(id_token=TOKEN))['token']
    user = a.current('Bearer ' + token)
    assert user['email'] == 'google.user@example.test' and user['name'] == 'Google User'
    with a.db() as c:
        assert c.execute('SELECT auth_provider FROM users').fetchone()[0] == 'google'
    with pytest.raises(HTTPException) as error:
        a.login(a.Credentials(email='google.user@example.test', password='AnyPassword123'))
    assert error.value.status_code == 401


def test_google_sign_in_links_existing_password_account(service, monkeypatch):
    a = service
    a.register(a.Register(email='google.user@example.test', name='Existing', password='Example12345!'))
    monkeypatch.setattr(a, 'verify_google_token', lambda token: claims())
    user = a.current('Bearer ' + a.google_login(a.GoogleToken(id_token=TOKEN))['token'])
    assert user['name'] == 'Existing'
    assert a.login(a.Credentials(email='google.user@example.test', password='Example12345!'))['token']


@pytest.mark.parametrize('bad', [claims(email_verified=False), claims(email='')])
def test_google_sign_in_rejects_unverified_email(service, monkeypatch, bad):
    monkeypatch.setattr(service, 'verify_google_token', lambda token: bad)
    with pytest.raises(HTTPException) as error:
        service.google_login(service.GoogleToken(id_token=TOKEN))
    assert error.value.status_code == 401


def test_google_sign_in_rejects_invalid_token(service, monkeypatch):
    def invalid(token):
        raise ValueError('Wrong audience')
    monkeypatch.setattr(service, 'verify_google_token', invalid)
    with pytest.raises(HTTPException) as error:
        service.google_login(service.GoogleToken(id_token=TOKEN))
    assert error.value.status_code == 401


def test_google_sign_in_unavailable_without_client_id(service, monkeypatch):
    monkeypatch.setattr(service, 'GOOGLE_CLIENT_ID', None)
    with pytest.raises(HTTPException) as error:
        service.google_login(service.GoogleToken(id_token=TOKEN))
    assert error.value.status_code == 503
