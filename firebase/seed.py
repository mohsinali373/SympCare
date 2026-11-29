"""Explicit Firebase seed operation using authorized application default credentials."""
import sys,json
from pathlib import Path
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'backend'))
import app
if app.cloud is None:raise SystemExit('Set Firebase configuration before seeding. No cloud writes performed.')
guidance=json.loads((root/'database/seeds/guidance.json').read_text())
items=[{'id':g['id'],'title':g['title'],'diet':g['diet'],'precautions':g['precautions'],'source_url':g['source'],'review_status':'Source checked; clinician review pending'} for g in guidance]
app.cloud.seed(app.symptoms({}),items,app.diseases({}))
print('Firebase catalogs seeded. No users or patient assessment data copied from SQLite.')
