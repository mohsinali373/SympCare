"""Load the demonstration rule set from database/seeds/rules.json.

All thresholds, labels and symptom groupings live in that file so that the API
and the Flutter app read them from one place instead of hard-coding them.
"""
from __future__ import annotations

import json
import os
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REQUIRED_KEYS = (
    'urgent_symptoms', 'urgent_message', 'triage', 'severity_scale', 'duration_limits',
    'age_limits', 'gender_options', 'default_category', 'symptom_categories',
    'guidance_triggers', 'personalization',
)


def rules_path() -> Path:
    return Path(os.getenv('SYMPC_RULES', str(ROOT / 'database' / 'seeds' / 'rules.json')))


@lru_cache(maxsize=1)
def load_rules() -> dict:
    data = json.loads(rules_path().read_text(encoding='utf-8'))
    missing = [key for key in REQUIRED_KEYS if key not in data]
    if missing:
        raise ValueError('Rule file is missing keys: ' + ', '.join(missing))
    levels = data['personalization']['levels']
    if [lvl['min_points'] for lvl in levels] != sorted(lvl['min_points'] for lvl in levels):
        raise ValueError('Personalization levels must be ordered by min_points')
    return data


def urgent_symptoms(rules: dict | None = None) -> set[str]:
    return set((rules or load_rules())['urgent_symptoms'])


def symptom_category(key: str, rules: dict | None = None) -> str:
    rules = rules or load_rules()
    for group in rules['symptom_categories']:
        if key in group['symptoms']:
            return group['name']
    return rules['default_category']


def triage_for(keys: set[str] | list[str], duration: int, severity: int, rules: dict | None = None) -> str:
    rules = rules or load_rules()
    if urgent_symptoms(rules) & set(keys):
        return 'urgent'
    limits = rules['triage']
    if severity >= limits['review_severity_at_least'] or duration >= limits['review_duration_days_at_least']:
        return 'review'
    return 'routine'


def guidance_topics(keys: set[str] | list[str], rules: dict | None = None) -> set[str]:
    rules = rules or load_rules()
    selected = set(keys)
    return {topic for topic, triggers in rules['guidance_triggers'].items() if selected & set(triggers)}


def public_rules(rules: dict | None = None) -> dict:
    """The subset of rules the app needs to render forms and labels."""
    rules = rules or load_rules()
    keys = ('version', 'review_status', 'urgent_banner', 'severity_scale', 'default_severity',
            'duration_limits', 'age_limits', 'gender_options', 'default_gender', 'default_category')
    return {key: rules[key] for key in keys if key in rules} | {
        'categories': [group['name'] for group in rules['symptom_categories']],
        'category_icons': {group['name']: group.get('icon', '') for group in rules['symptom_categories']},
        'risk_levels': [{'name': lvl['name'], 'advice': lvl['advice']} for lvl in rules['personalization']['levels']],
        'personalization_method': rules['personalization']['method'],
    }
