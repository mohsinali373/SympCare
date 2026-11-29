"""Personalization, plain explanations, rules, performance report and feedback."""
import importlib
import sys
from pathlib import Path

import pytest
from fastapi import HTTPException
from pydantic import ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from explain import plain_summary
from personalization import personalized_risk
from rules import guidance_topics, load_rules, public_rules, symptom_category, triage_for

WEIGHTS = {'cough': 4, 'high_fever': 7, 'runny_nose': 5}


@pytest.fixture
def service(tmp_path, monkeypatch):
    monkeypatch.setenv('SYMPC_DATABASE', str(tmp_path / 'features.sqlite3'))
    import app
    return importlib.reload(app)


def register(a, email='feature@example.test'):
    token = a.register(a.Register(email=email, name='Feature', password='Example12345!'))['token']
    return a.current('Bearer ' + token)


def test_rules_drive_triage_categories_and_guidance():
    rules = load_rules()
    assert triage_for(['chest_pain'], 1, 1, rules) == 'urgent'
    assert triage_for(['cough'], rules['triage']['review_duration_days_at_least'], 1, rules) == 'review'
    assert triage_for(['cough'], 1, rules['triage']['review_severity_at_least'], rules) == 'review'
    assert triage_for(['cough'], 1, 1, rules) == 'routine'
    assert symptom_category('cough', rules) == 'Breathing & chest'
    assert symptom_category('not_a_symptom', rules) == rules['default_category']
    assert guidance_topics(['cough', 'headache'], rules) == {'respiratory', 'headache'}
    public = public_rules(rules)
    assert [s['label'] for s in public['severity_scale']][0] == 'Mild'
    assert public['categories'] and public['gender_options'] and public['risk_levels']


def test_personalization_raises_level_with_profile_and_context():
    young = {'age': 22, 'medical_history': ''}
    older = {'age': 70, 'medical_history': 'Type 2 diabetes and asthma'}
    low = personalized_risk(young, ['cough'], 1, 1, 'routine', WEIGHTS)
    high = personalized_risk(older, ['cough', 'high_fever'], 5, 14, 'review', WEIGHTS)
    assert low['level'] == 'Low'
    assert high['level'] == 'High' and high['points'] > low['points']
    history = next(f for f in high['factors'] if f['factor'] == 'Medical history')
    assert 'Diabetes' in history['detail'] and 'Asthma' in history['detail']
    assert sum(f['points'] for f in high['factors']) == high['points']


def test_urgent_rule_forces_highest_level():
    result = personalized_risk({'age': 25, 'medical_history': ''}, ['chest_pain'], 1, 0, 'urgent', WEIGHTS)
    assert result['level'] == load_rules()['personalization']['urgent_level']
    assert result['factors'][0]['factor'] == 'Urgent symptom rule'


def test_missing_age_is_reported_not_guessed():
    result = personalized_risk({'age': None, 'medical_history': ''}, ['cough'], 2, 1, 'routine', WEIGHTS)
    age = next(f for f in result['factors'] if f['factor'] == 'Age group')
    assert age['points'] == 0 and age['detail'] == 'Not provided in profile'


def test_plain_summary_uses_shap_direction():
    predictions = [{'label': 'Common Cold', 'classifier_score': .7}, {'label': 'Allergy', 'classifier_score': .2}]
    explanations = [
        {'symptom': 'Cough', 'contribution': .3, 'present': True},
        {'symptom': 'Chills', 'contribution': -.1, 'present': False},
        {'symptom': 'Itching', 'contribution': -.05, 'present': True},
    ]
    lines = plain_summary(predictions, explanations)
    assert 'Common Cold' in lines[0]
    assert any('cough' in line and 'toward Common Cold' in line for line in lines)
    assert any('Chills' in line for line in lines)
    assert any('Allergy' in line for line in lines)
    assert plain_summary([], explanations) == []


def test_assessment_contains_personalized_risk_and_plain_explanation(service):
    a = service
    user = register(a)
    a.profile(a.Profile(name='Feature', age=70, gender='Female', medical_history='asthma'), user)
    token = a.login(a.Credentials(email='feature@example.test', password='Example12345!'))['token']
    user = a.current('Bearer ' + token)
    r = a.assess(a.Assessment(symptoms=['cough', 'runny_nose'], severity=4, duration_days=10, consent=True), user)
    assert r['risk_assessment']['level'] in {lvl['name'] for lvl in load_rules()['personalization']['levels']}
    assert any(f['factor'] == 'Age group' and f['detail'] == '65+' for f in r['risk_assessment']['factors'])
    assert r['plain_explanation'] and r['predictions'][0]['label'] in r['plain_explanation'][0]
    row = a.history(user)[0]
    assert row['top_label'] == r['predictions'][0]['label'] and row['risk_level'] == r['risk_assessment']['level']


def test_profile_rejects_unknown_gender(service):
    with pytest.raises(ValidationError):
        service.Profile(name='X', gender='Unknown value')


def test_feedback_roundtrip_validation_and_isolation(service):
    a = service
    user = register(a)
    other = register(a, 'other-feature@example.test')
    r = a.assess(a.Assessment(symptoms=['cough'], consent=True), user)
    assert a.get_feedback(r['id'], user) is None
    label = r['predictions'][0]['label']
    saved = a.put_feedback(r['id'], a.Feedback(usefulness=4, explanation_clarity=5, trust=3, confirmed_condition=label), user)
    assert saved['usefulness'] == 4 and saved['confirmed_condition'] == label
    updated = a.put_feedback(r['id'], a.Feedback(usefulness=2, explanation_clarity=2, trust=2, comment='Changed'), user)
    assert updated['usefulness'] == 2 and updated['confirmed_condition'] is None
    with pytest.raises(HTTPException) as error:
        a.put_feedback(r['id'], a.Feedback(usefulness=1, explanation_clarity=1, trust=1, confirmed_condition='Not modelled'), user)
    assert error.value.status_code == 422
    with pytest.raises(HTTPException) as error:
        a.get_feedback(r['id'], other)
    assert error.value.status_code == 404
    with pytest.raises(ValidationError):
        a.Feedback(usefulness=6, explanation_clarity=1, trust=1)
    import feedback
    with a.db() as c:
        assert feedback.summary(c)['responses'] == 1
    a.delete(r['id'], user)
    with a.db() as c:
        assert feedback.summary(c)['responses'] == 0


def test_model_performance_and_lime(service):
    a = service
    user = register(a)
    perf = a.performance(user)
    assert perf['held_out']['per_class'] and perf['calibrated'] is False
    assert {row['model'] for row in perf['cross_validation']['rows']} >= {'random_forest', 'svm', 'logistic_regression'}
    r = a.assess(a.Assessment(symptoms=['cough', 'runny_nose'], consent=True), user)
    lime = a.lime_report(r['id'], user)
    assert lime['method'] == 'LIME' and lime['factors']
    assert all('=' not in name for name, _ in lime['factors'])
    assert len(lime['items']) == len(lime['factors'])
    assert {'symptom', 'present', 'contribution'} <= set(lime['items'][0])


def test_lime_labels_are_readable():
    from provisional import readable_factor
    assert readable_factor('chills=1') == 'Chills · present'
    assert readable_factor('continuous_sneezing=0') == 'Continuous sneezing · absent'
    assert readable_factor('high_fever') == 'High fever'


def test_plain_summary_plural_agreement():
    predictions = [{'label': 'Allergy', 'classifier_score': .5}]
    explanations = [
        {'symptom': 'Shivering', 'contribution': -.05, 'present': False},
        {'symptom': 'Itching', 'contribution': -.04, 'present': False},
    ]
    line = plain_summary(predictions, explanations)[-1]
    assert 'are common' in line and 'report them' in line


def test_history_matching_ignores_negation_and_partial_words():
    base = {'age': 30}
    none = personalized_risk(base | {'medical_history': 'No diabetes. Heartburn after meals, immunised last year.'},
                             ['cough'], 1, 1, 'routine', WEIGHTS)
    history = next(f for f in none['factors'] if f['factor'] == 'Medical history')
    assert history['points'] == 0
    some = personalized_risk(base | {'medical_history': 'Diabetic, but no asthma; currently pregnant'},
                             ['cough'], 1, 1, 'routine', WEIGHTS)
    detail = next(f for f in some['factors'] if f['factor'] == 'Medical history')['detail']
    assert 'Diabetes' in detail and 'Pregnancy' in detail and 'Asthma' not in detail


def test_seed_accounts_creates_demo_history_and_production_account(service, tmp_path):
    import accounts
    a = service
    creds = tmp_path / 'accounts.txt'
    first = accounts.seed_accounts(a, creds)
    assert first['demo_assessments_created'] == len(accounts.DEMO['assessments'])
    text = creds.read_text(encoding='utf-8')
    passwords = [line.split(': ', 1)[1] for line in text.splitlines() if line.startswith('Password: ')]
    assert len(passwords) == 2 and all(len(p) >= 10 for p in passwords)
    demo = a.current('Bearer ' + a.login(a.Credentials(email=accounts.DEMO['email'], password=passwords[0]))['token'])
    assert len(a.history(demo)) == len(accounts.DEMO['assessments']) and demo['age'] == accounts.DEMO['profile']['age']
    with a.db() as c:
        assert c.execute('SELECT count(*) FROM feedback').fetchone()[0] == len(accounts.DEMO['feedback'])
    prod = a.current('Bearer ' + a.login(a.Credentials(email=accounts.PRODUCTION['email'], password=passwords[1]))['token'])
    assert a.history(prod) == []
    second = accounts.seed_accounts(a, creds)
    assert second['demo_assessments_created'] == 0, 'rerun rotates passwords without duplicating data'
    with pytest.raises(HTTPException):
        a.login(a.Credentials(email=accounts.DEMO['email'], password=passwords[0]))


def test_session_expiry_is_reported(service):
    a = service
    auth = a.register(a.Register(email='expiry@example.test', name='E', password='Example12345!'))
    assert auth['expires_in'] == a.SESSION_SECONDS and auth['expires_at'] > 0


def test_lime_item_structure():
    from provisional import lime_item
    assert lime_item('chills=1', .2) == {'symptom': 'Chills', 'present': True, 'contribution': .2}
    assert lime_item('high_fever=0', -.1)['present'] is False
