"""Dictionary symptom matcher with limited negation handling."""
from __future__ import annotations

import re

NEGATION = re.compile(r'\b(no|not|without|deny|denies)\b(?:\W+\w+){0,3}\W*$')
CLAUSE_BREAK = re.compile(r'[.!?;\n]|\bbut\b|\bhowever\b')
LOOKBEHIND_CHARS = 35


def parse_text(text: str, catalog: list[tuple[str, str, str]]) -> list[str]:
    """Return catalog keys whose aliases appear in text and are not negated."""
    text = text.lower()
    found = []
    for key, _, aliases in catalog:
        for alias in aliases.split('|'):
            for match in re.finditer(r'\b' + re.escape(alias) + r'\b', text):
                prefix = CLAUSE_BREAK.split(text[max(0, match.start() - LOOKBEHIND_CHARS):match.start()])[-1]
                if not NEGATION.search(prefix):
                    found.append(key)
    return sorted(set(found))
