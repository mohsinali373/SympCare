"""User feedback on an assessment: usability ratings and an optional confirmed condition.

Confirmed conditions are stored for a future, supervised retraining review.
They are never fed back into the active model automatically.
"""
from __future__ import annotations

import sqlite3

RATING_FIELDS = ('usefulness', 'explanation_clarity', 'trust')


def save_feedback(conn: sqlite3.Connection, assessment_id: str, user_id: str, data: dict) -> dict:
    conn.execute(
        'INSERT INTO feedback(assessment_id,user_id,usefulness,explanation_clarity,trust,confirmed_condition,comment) '
        'VALUES(?,?,?,?,?,?,?) ON CONFLICT(assessment_id) DO UPDATE SET usefulness=excluded.usefulness, '
        'explanation_clarity=excluded.explanation_clarity, trust=excluded.trust, '
        'confirmed_condition=excluded.confirmed_condition, comment=excluded.comment, updated_at=CURRENT_TIMESTAMP',
        (assessment_id, user_id, data['usefulness'], data['explanation_clarity'], data['trust'],
         data.get('confirmed_condition'), data.get('comment', '')),
    )
    return get_feedback(conn, assessment_id, user_id)


def get_feedback(conn: sqlite3.Connection, assessment_id: str, user_id: str) -> dict | None:
    row = conn.execute(
        'SELECT usefulness,explanation_clarity,trust,confirmed_condition,comment,updated_at FROM feedback '
        'WHERE assessment_id=? AND user_id=?', (assessment_id, user_id)).fetchone()
    return dict(row) if row else None


def summary(conn: sqlite3.Connection) -> dict:
    """Aggregate, anonymous counts for the evaluation chapter. Local maintenance use only."""
    count = conn.execute('SELECT count(*) FROM feedback').fetchone()[0]
    means = {}
    for field in RATING_FIELDS:
        value = conn.execute(f'SELECT avg({field}) FROM feedback').fetchone()[0]
        means[field] = round(value, 2) if value is not None else None
    confirmed = {row[0]: row[1] for row in conn.execute(
        'SELECT confirmed_condition,count(*) FROM feedback WHERE confirmed_condition IS NOT NULL '
        'GROUP BY confirmed_condition ORDER BY 2 DESC')}
    return {'responses': count, 'means': means, 'confirmed_conditions': confirmed}
