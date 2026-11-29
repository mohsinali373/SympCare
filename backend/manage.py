"""Explicit local maintenance commands; never deletes user records."""
import argparse, json, sqlite3
import sys
from datetime import datetime, timezone
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import app

parser=argparse.ArgumentParser()
parser.add_argument('command',choices=['init','check','backup','openapi','seed-demo','seed-accounts','feedback-summary'])
args=parser.parse_args()
if args.command=='init':
    app.migrate(); print('Migrations applied; symptom and guidance seeds present:',app.DB)
elif args.command=='check':
    with app.db() as c:
        print('Integrity:',c.execute('PRAGMA integrity_check').fetchone()[0])
        print('Foreign key issues:',len(c.execute('PRAGMA foreign_key_check').fetchall()))
        for table in ['users','symptoms','assessments','assessment_symptoms','guidance','diseases','model_registry','feedback']:
            print(table,c.execute('SELECT count(*) FROM '+table).fetchone()[0])
elif args.command=='backup':
    stamp=datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    target=app.ROOT/'database'/'backups'/f'sympcare-{stamp}.sqlite3'
    target.parent.mkdir(exist_ok=True)
    with app.db() as src,sqlite3.connect(target) as dst: src.backup(dst)
    print('Consistent SQLite backup:',target)
elif args.command=='openapi':
    p=app.ROOT/'docs'/'openapi.json';p.parent.mkdir(exist_ok=True)
    p.write_text(json.dumps(app.app.openapi(),indent=2)); print(p)
elif args.command=='feedback-summary':
    import feedback
    with app.db() as c: print(json.dumps(feedback.summary(c),indent=2))
elif args.command=='seed-accounts':
    import accounts
    result=accounts.seed_accounts(app,app.ROOT/'.local-cache'/'accounts.txt')
    print('Demo assessments created:',result['demo_assessments_created'])
    print('Credentials written to (gitignored):',result['credentials_file'])
elif args.command=='seed-demo':
    import os
    password=os.getenv('SYMPC_DEMO_PASSWORD')
    if not password or len(password)<10: raise SystemExit('Set SYMPC_DEMO_PASSWORD (10+ characters). No default account password is shipped.')
    email='demo@example.test'
    with app.db() as c: exists=c.execute('SELECT id FROM users WHERE email=?',(email,)).fetchone()
    if exists: raise SystemExit('Demo account already exists; no changes made.')
    auth=app.register(app.Register(name='Demo Student',email=email,password=password))
    user=app.current('Bearer '+auth['token'])
    app.assess(app.Assessment(symptoms=['cough','runny_nose'],consent=True),user)
    app.logout(user,'Bearer '+auth['token'])
    print('Fictional demo account and one labeled assessment created:',email)
