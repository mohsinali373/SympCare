"""Expose the saved model evaluation (held-out split and cross-validated comparison)."""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
METRIC_KEYS = ('accuracy', 'macro_precision', 'macro_recall', 'macro_f1')


def _resolve(value: str | Path) -> Path:
    path = Path(value)
    return path if path.is_absolute() else ROOT / path


def _held_out(artifact_dir: Path) -> dict | None:
    path = artifact_dir / 'evaluation.json'
    if not path.exists():
        return None
    data = json.loads(path.read_text(encoding='utf-8'))
    report = data['classification_report']
    classes = data['class_order']
    return {
        'evaluation_type': data['evaluation_type'],
        'accuracy': data['accuracy'],
        'per_class': [{'label': label, 'precision': report[label]['precision'], 'recall': report[label]['recall'],
                       'f1': report[label]['f1-score'], 'support': int(report[label]['support'])} for label in classes],
        'macro': {'precision': report['macro avg']['precision'], 'recall': report['macro avg']['recall'],
                  'f1': report['macro avg']['f1-score']},
        'class_order': classes,
        'confusion_matrix': data['confusion_matrix'],
    }


def _comparison(path: Path | None) -> dict | None:
    if path is None or not path.exists():
        return None
    data = json.loads(path.read_text(encoding='utf-8'))
    rows = [{
        'protocol': row['protocol'], 'model': row['model'], 'folds': row['folds'],
        **{key: row[f'fold_mean_{key}'] for key in METRIC_KEYS},
        **{f'{key}_sd': row[f'fold_sd_{key}'] for key in METRIC_KEYS},
    } for row in data['comparison']]
    audit = data['audit']
    return {'rows': rows, 'unique_patterns': audit['unique_patterns'], 'raw_rows': audit['raw_rows'],
            'duplicates_removed': audit['exact_duplicate_rows_removed'], 'class_counts': audit['class_counts'],
            'repeats': audit.get('repeats'), 'k': audit.get('k')}


def model_performance(config: dict) -> dict:
    report_path = config.get('comparison_report')
    return {
        'held_out': _held_out(_resolve(config['artifact_dir'])),
        'cross_validation': _comparison(_resolve(report_path) if report_path else None),
        'calibrated': False,
        'clinical_validation': False,
        'interpretation': config.get('performance_notice', ''),
    }
