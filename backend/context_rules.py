"""Describe the existing symptom-context rules without changing model output."""

def describe_context(profile, severity, duration, triage):
    age = profile.get('age')
    age_group = ('Not provided' if age is None else
                 '18-39' if age < 40 else '40-64' if age < 65 else '65+')
    gender = profile.get('gender') or 'Not provided'
    reasons = []
    if severity >= 4:
        reasons.append('Reported severity is at least 4 out of 5.')
    if duration >= 7:
        reasons.append('Reported duration is at least 7 days.')
    if triage == 'urgent':
        reasons.insert(0, 'The existing urgent symptom rule takes precedence.')
    elif not reasons:
        reasons.append('Neither demonstration review threshold was reached.')
    return (
        'Context review - rule-based, not learned, not clinically validated. '
        f'Age group: {age_group}. Gender: {gender}. '
        'Age group, gender and medical history do not change the indicator. '
        + ' '.join(reasons)
        + ' This context layer does not change the classifier score or Tree SHAP contributions.'
    )
