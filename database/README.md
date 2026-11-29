# Local database

Migration `004_symptom_metadata.sql` adds category, description, optional source severity weight and active status to the symptom master. The API exposes active-model categories for UI filtering. Severity weights remain null for the synthetic catalog; no clinical weight is invented.

Migration `003_dataset_catalog.sql` adds a disease-content catalog and model registry for the configurable provisional Kaggle adapter. These tables remain empty until a real, locally trained dataset artifact is activated; software-test fixture records are confined to test databases.

`sympcare.sqlite3` is initialized by the API or `python backend/manage.py init`.
It contains no preconfigured user password. Sign up in the app, or explicitly set `SYMPC_DEMO_PASSWORD` then run `python backend/manage.py seed-demo` to create fictional sample history. Catalog seeds (10 symptoms) and three sourced general-information entries are idempotent.

`migrations/001_initial.sql` creates users, hashed bearer sessions, symptoms, assessments and assessment-to-symptom links. `002_profiles_guidance.sql` adds adult demographic context, optional history, a historical context snapshot and guidance. Migrations run under `BEGIN IMMEDIATE`; migration version recording and DDL commit together. Every connection enables foreign keys. WAL and a busy timeout support local concurrency. Parameterized statements protect user input.

Relationships: users 1:N sessions; users 1:N assessments; assessments N:M symptoms through assessment_symptoms. Deleting an assessment cascades its symptom links. Reports embed model predictions, SHAP values, notices and guidance snapshots as checked JSON. This retains what was shown at assessment time instead of silently changing historical reports when seed content is revised. `context_json` stores the profile snapshot, explicitly excluded from the demo classifier. Raw NLP free text is not retained.

Checks: `python backend/manage.py check`. Backup: `python backend/manage.py backup` uses SQLite's backup API, including committed WAL data. To restore, stop the server, retain the current database and associated WAL/SHM files as a backup, then copy a consistent backup to `database/sympcare.sqlite3`; restart and check integrity. Never restore over a running database.

The file is unencrypted and intended for fictional local demonstration data. Production privacy, encryption, retention and cloud synchronization are not implemented. Firebase deployment mapping and deny-all starter rules are in `firebase/`.
