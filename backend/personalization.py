"""Personalized attention level built from the user's profile and reported context.

The classifier only learned symptom patterns (the dataset has no demographic
labels), so personalization is a transparent, configurable rule layer. Every
point added is returned as a named factor so the user can see why.
"""
from __future__ import annotations

import re

from rules import load_rules


def _band(value: int, bands: list[dict], key: str) -> dict:
    chosen = bands[0]
    for band in bands:
        if value >= band[key]:
            chosen = band
    return chosen


_NEGATION_WINDOW_WORDS = 3


def _negated(text: str, start: int, negations: list[str]) -> bool:
    clause = re.split(r'[.,;:!?\n]|\bbut\b', text[:start])[-1]
    preceding = clause.split()[-_NEGATION_WINDOW_WORDS:]
    return any(word in negations for word in preceding)


def _history_conditions(history: str, terms: dict[str, str], negations: list[str]) -> list[str]:
    """Match terms at word starts, skipping ones negated just before them."""
    text = (history or '').lower()
    found = []
    for term, label in terms.items():
        for match in re.finditer(r'\b' + re.escape(term), text):
            if not _negated(text, match.start(), negations):
                found.append(label)
                break
    return list(dict.fromkeys(found))


def _level_for(points: int, levels: list[dict]) -> dict:
    chosen = levels[0]
    for level in levels:
        if points >= level['min_points']:
            chosen = level
    return chosen


def _factor(label: str, points: int, detail: str) -> dict:
    return {'factor': label, 'points': points, 'detail': detail}


def personalized_risk(profile: dict, keys: list[str], severity: int, duration: int,
                      triage: str, severity_weights: dict[str, int], rules: dict | None = None) -> dict:
    rules = rules or load_rules()
    cfg = rules['personalization']
    factors = []

    severity_points = int(cfg['severity_points'][str(severity)])
    factors.append(_factor('Reported severity', severity_points, f'{severity} of 5'))

    duration_band = _band(duration, cfg['duration_points'], 'min_days')
    factors.append(_factor('Duration', duration_band['points'], f'{duration} day(s)'))

    age = profile.get('age')
    if age is None:
        factors.append(_factor('Age group', 0, 'Not provided in profile'))
    else:
        age_band = _band(age, cfg['age_points'], 'min_age')
        factors.append(_factor('Age group', age_band['points'], age_band['label']))

    history_cfg = cfg['history']
    conditions = _history_conditions(profile.get('medical_history', ''), history_cfg['terms'],
                                     history_cfg.get('negation_words', []))
    history_points = min(history_cfg['max_points'], history_cfg['points_per_condition'] * len(conditions))
    factors.append(_factor('Medical history', history_points,
                           ', '.join(conditions) if conditions else 'No listed long-term condition recognised'))

    burden_cfg = cfg['symptom_burden']
    weights = [severity_weights[k] for k in keys if k in severity_weights]
    mean_weight = sum(weights) / len(weights) if weights else 0
    burden_points = round(burden_cfg['max_points'] * min(mean_weight, burden_cfg['max_weight']) / burden_cfg['max_weight'])
    factors.append(_factor('Symptom burden', burden_points,
                           f'Average dataset severity weight {mean_weight:.1f} of {burden_cfg["max_weight"]}' if weights
                           else 'No weighted symptoms selected'))

    points = sum(f['points'] for f in factors)
    levels = cfg['levels']
    if triage == 'urgent':
        level = next(lvl for lvl in levels if lvl['name'] == cfg['urgent_level'])
        factors.insert(0, _factor('Urgent symptom rule', 0, 'An urgent symptom overrides the points total'))
    else:
        level = _level_for(points, levels)
    max_points = (max(int(v) for v in cfg['severity_points'].values())
                  + max(b['points'] for b in cfg['duration_points'])
                  + max(b['points'] for b in cfg['age_points'])
                  + history_cfg['max_points'] + burden_cfg['max_points'])
    return {
        'level': level['name'],
        'points': points,
        'max_points': max_points,
        'advice': level['advice'],
        'factors': factors,
        'method': cfg['method'],
        'review_status': rules['review_status'],
    }
