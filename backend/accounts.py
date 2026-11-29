"""Create the demo and production accounts through the real API code paths.

Every record (users, sessions, assessments, symptom links, feedback) is
written by the same functions the app uses, so it lands in the database
exactly like user-created data. Passwords are random and written only to a
gitignored local file; nothing is printed or committed.
"""
from __future__ import annotations

import secrets
from pathlib import Path

PASSWORD_BYTES = 12

DEMO = {
    'email': 'demo@sympcare.test',
    'name': 'Ayesha Demo',
    'profile': {'age': 34, 'gender': 'Female', 'medical_history': 'Mild asthma (fictional demo profile)'},
    'assessments': [
        {'symptoms': ['continuous_sneezing', 'runny_nose', 'watering_from_eyes'], 'duration_days': 2, 'severity': 2},
        {'symptoms': ['cough', 'high_fever', 'chills', 'fatigue'], 'duration_days': 5, 'severity': 4},
        {'symptoms': ['acidity', 'indigestion', 'stomach_pain'], 'duration_days': 9, 'severity': 3},
        {'symptoms': ['headache', 'blurred_and_distorted_vision', 'stiff_neck'], 'duration_days': 1, 'severity': 3},
    ],
    'feedback': [
        {'usefulness': 5, 'explanation_clarity': 4, 'trust': 4, 'comment': 'Clear explanation (demo feedback).'},
        {'usefulness': 4, 'explanation_clarity': 5, 'trust': 3, 'comment': 'Liked the plain-language summary (demo feedback).'},
    ],
}
PRODUCTION = {'email': 'user@sympcare.test', 'name': 'SympCare User'}


def new_password() -> str:
    return secrets.token_urlsafe(PASSWORD_BYTES)


def ensure_account(app, email: str, name: str, password: str) -> dict:
    """Create the account, or rotate its password if it already exists; returns the user row."""
    with app.db() as c:
        row = c.execute('SELECT id FROM users WHERE email=?', (email,)).fetchone()
        if row:
            c.execute('UPDATE users SET password_hash=? WHERE id=?', (app.pw(password), row['id']))
    if not row:
        app.register(app.Register(email=email, name=name, password=password))
    token = app.login(app.Credentials(email=email, password=password))['token']
    user = app.current('Bearer ' + token)
    app.logout(user, 'Bearer ' + token)
    return user


def seed_demo_history(app, user: dict) -> int:
    """Adds sample assessments and feedback once; returns how many were created."""
    if app.history(user):
        return 0
    app.profile(app.Profile(name=user['name'], **DEMO['profile']), user)
    with app.db() as c:
        user = dict(c.execute('SELECT id,email,name,age,gender,medical_history FROM users WHERE id=?', (user['id'],)).fetchone())
    reports = [app.assess(app.Assessment(consent=True, **item), user) for item in DEMO['assessments']]
    for report, answers in zip(reports, DEMO['feedback']):
        app.put_feedback(report['id'], app.Feedback(confirmed_condition=report['predictions'][0]['label'], **answers), user)
    return len(reports)


def write_credentials(path: Path, accounts: list[tuple[str, str, str]]) -> None:
    lines = ['SympCare local accounts (fictional; local SQLite only; this folder is gitignored)', '']
    for label, email, password in accounts:
        lines += [f'[{label}]', f'Email: {email}', f'Password: {password}', '']
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text('\n'.join(lines), encoding='utf-8')


def seed_accounts(app, credentials_path: Path) -> dict:
    demo_password, production_password = new_password(), new_password()
    demo = ensure_account(app, DEMO['email'], DEMO['name'], demo_password)
    created = seed_demo_history(app, demo)
    ensure_account(app, PRODUCTION['email'], PRODUCTION['name'], production_password)
    write_credentials(credentials_path, [
        ('Demo account - preloaded profile, assessments and feedback', DEMO['email'], demo_password),
        ('Production account - empty, ready for real use', PRODUCTION['email'], production_password),
    ])
    return {'demo_assessments_created': created, 'credentials_file': str(credentials_path)}
