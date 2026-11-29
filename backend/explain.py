"""Turn Tree SHAP contributions into short, human-readable sentences."""
from __future__ import annotations


def _join(items: list[str]) -> str:
    if len(items) <= 1:
        return ''.join(items)
    return ', '.join(items[:-1]) + ' and ' + items[-1]


def plain_summary(predictions: list[dict], explanations: list[dict], limit: int = 3) -> list[str]:
    """Explain the leading class using the strongest SHAP contributions."""
    if not predictions or not explanations:
        return []
    top = predictions[0]['label']
    present_for = [e['symptom'].lower() for e in explanations if e['present'] and e['contribution'] > 0][:limit]
    present_against = [e['symptom'].lower() for e in explanations if e['present'] and e['contribution'] < 0][:limit]
    absent_for = [e['symptom'].lower() for e in explanations if not e['present'] and e['contribution'] > 0][:limit]
    absent_against = [e['symptom'].lower() for e in explanations if not e['present'] and e['contribution'] < 0][:limit]

    lines = [f'The model matched your symptoms most closely to the {top} pattern in its training data.']
    if present_for:
        lines.append(f'Reporting {_join(present_for)} moved the result toward {top}.')
    if present_against:
        lines.append(f'Reporting {_join(present_against)} is less typical of {top} in the data and lowered that score.')
    if absent_for:
        lines.append(f'Not reporting {_join(absent_for)} also fitted {top}.')
    if absent_against:
        plural = len(absent_against) > 1
        lines.append(f'{_join(absent_against).capitalize()} {"are" if plural else "is"} common in {top} examples; '
                     f'because you did not report {"them" if plural else "it"}, the score was lowered.')
    if len(predictions) > 1:
        runner_up = predictions[1]
        lines.append(f'The next closest pattern was {runner_up["label"]} '
                     f'({runner_up["classifier_score"]:.0%} vs {predictions[0]["classifier_score"]:.0%}).')
    return lines
