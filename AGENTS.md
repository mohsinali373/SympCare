# AGENTS.md — SympCare project guide for AI agents

Read this file before you change anything. It is the single source of truth for what exists, where it lives, and what is still open.

## Mandatory rule: keep this file current

**After every action that changes the project, update this file in the same change.** That means code, data, schema, scripts, dependencies or docs.

- Update every section your change affects: *Project map*, *What is built*, *API endpoints*, *Data and configuration*, *Open work*.
- Add one dated line to *Change log* (newest first), in the form `YYYY-MM-DD — what changed — files`.
- If you add a file, put it in the *Project map*. If you delete one, remove it.
- If something stops working or a test fails, record it under *Open work*. Never mark it done.
- Do not claim anything you did not verify. Write "not verified" instead.

## What the project is

An NUML Final Year Project: an AI-powered mobile symptom checker for early disease risk assessment using explainable machine learning. Proposal authors: Malik Yousaf, Alishay Khan and Talha Ikram. Supervisor: Asim Abdul Qadir.

- **Frontend:** Flutter (Dart), with web and Android targets, in `mobile/`.
- **Backend:** Python FastAPI in `backend/`, with SQLite by default and an optional Firebase provider.
- **ML:** scikit-learn Random Forest trained on the Kaggle dataset `itachi9604/disease-symptom-description-dataset`, limited to five classes (Allergy, Common Cold, GERD, Gastroenteritis, Migraine). The dataset is *Provisional — Pending Supervisor Approval*.
- **XAI:** Tree SHAP for every assessment, LIME on demand, and a plain-language summary.
- **Not a diagnosis tool.** There is no clinical validation. Keep every disclaimer in place.

## Project map

```
AGENTS.md / CLAUDE.md      this guide (CLAUDE.md imports AGENTS.md)
README.md                  human-facing overview and manual run steps
Setup-SympCare.cmd         ONE-CLICK: installs everything, builds, then runs the app
Run-SympCare.cmd           ONE-CLICK: runs backend + web app (after setup)
Launch-All.cmd             same as Run-SympCare.cmd (kept for the report's user manual)
scripts/
  Setup-SympCare.ps1       full setup: Python venv, pip deps, DB init, Flutter SDK, web build
  Run-SympCare.ps1         starts the API (8000) and the web app (8080), opens the browser
  Runtime.ps1              shared Find-Python / Find-Flutter helpers for the older scripts
  (older per-step scripts: Setup-Backend, Start-Backend, Setup-Mobile, Start-Mobile, Preview-Web, Test-Backend)
backend/
  app.py                   FastAPI app: auth, profile, catalog, NLP, assessments, history, feedback, PDF
  rules.py                 loads database/seeds/rules.json (triage, categories, labels, weights)
  personalization.py       personalised attention level (age, history, severity, duration, symptom weights)
  explain.py               plain-language sentences from SHAP values
  performance.py           model performance report (held-out + cross-validation)
  feedback.py              feedback storage and anonymous summary
  nlp.py                   dictionary symptom matcher with negation
  provisional.py           loads the trained model, runs SHAP/LIME, readable LIME labels
  reporting.py             dependency-free PDF report
  firebase_store.py        optional Firebase Auth/Firestore provider
  manage.py                CLI: init | check | backup | openapi | seed-demo | feedback-summary
  tests/                   pytest suites (services, API, pipeline, firebase contract, features)
database/
  migrations/001-005_*.sql versioned schema (005 = feedback table)
  seeds/rules.json         ALL rule thresholds, labels and weights (no hard-coding elsewhere)
  seeds/guidance.json      NHS-sourced diet/precaution topics
  sympcare.sqlite3         local DB (gitignored; contains accounts)
dataset/                   raw Kaggle CSVs, aliases, config.json, processed split
ml/                        pipeline.py, train.py, artifacts/provisional/ (model.joblib + manifest + evaluation)
mobile/
  lib/main.dart            app entry
  lib/api.dart             HTTP client (base URL configurable in the app)
  lib/core/                tokens.dart (palette/spacing/motion), theme.dart, session.dart (AppSession state)
  lib/widgets/             glass panels, 3D depth orb, scroll reveal/tilt/press motion, backdrop, shared bits
  lib/screens/             shell, auth, home, assess (+controls), result (+sections, feedback), library (history/guidance/profile), model
  assets/fonts/            Outfit (SIL OFL)
  test/                    widget, workflow and API-client tests
docs/                      final report (docx), evaluation outputs, verification logs, older status notes
firebase/                  optional Firebase rules/config templates
```

## What is built (verified 2026-11-29)

| Proposal item | Status |
|---|---|
| Account sign-up, sign-in, sign-out, sessions | Done (SQLite; PBKDF2 hashes; expiring hashed tokens) |
| Profile: age, gender, medical history | Done |
| Symptom input: search, categories, free-text NLP with confirmation | Done |
| Severity and duration context, consent | Done (limits come from rules.json) |
| ML prediction (Random Forest) | Done (provisional dataset) |
| Model comparison RF / SVM / LR, with accuracy, precision, recall and F1 | Done; shown on the in-app *Model performance* page |
| SHAP explanation | Done (diverging bars) |
| LIME explanation | Done (on demand; readable labels) |
| Plain-language explanation | Done |
| Personalised risk / attention level | Done (transparent rule layer; the classifier stays symptoms-only) |
| Urgent symptom override | Done |
| Diet and precaution guidance | Done (NHS-sourced, clinician review pending) |
| History, report reopen, delete | Done |
| PDF preview and export | Done |
| Feedback (usefulness, clarity, trust, confirmed condition) | Done; `manage.py feedback-summary` |
| UI: glass panels, Outfit, 3D orb, scroll-synced reveal, tilt, transitions | Done; respects reduce-motion |
| Firebase cloud storage | Code only; not connected to a live project |

Last verified test results: backend `pytest` 38 passed; Flutter `flutter test` 7 passed; `flutter analyze` 0 errors and 0 warnings (21 infos, all about `material.dart` being deprecated in Flutter 3.50).

## API endpoints (FastAPI, http://127.0.0.1:8000/docs)

Public: `GET /health`, `GET /rules`, `GET /model`, `POST /auth/register`, `POST /auth/login`.
Signed in (Bearer token): `POST /auth/logout`, `GET|PUT /me`, `GET /symptoms`, `GET /guidance`, `GET /diseases`, `POST /nlp/parse`, `POST /assessments`, `GET /assessments`, `GET|DELETE /assessments/{id}`, `GET /assessments/{id}/lime`, `GET /assessments/{id}/report` (PDF), `GET|PUT /assessments/{id}/feedback`, `GET /model/performance`.

## Data and configuration

- Rules, thresholds, labels and weights are in `database/seeds/rules.json`, served by `/rules`. Change behaviour there, not in code.
- Model settings are in `dataset/config.json` (artifact dir, comparison report path, disease scope).
- Environment variables: `SYMPC_DATABASE`, `SYMPC_RULES`, `SYMPC_SESSION_SECONDS`, `SYMPC_CORS_ORIGINS`, `SYMPC_STORAGE`, `SYMPC_DATASET_CONFIG`.
- A local test account for manual checks is in `.local-cache/test-account.txt` (gitignored).

## Conventions

- No hard-coded thresholds, labels or mock data in app or API code. Add them to `rules.json` or the database.
- Keep files small and focused (aim under 400 lines). Flutter screens go in `lib/screens/`, reusable UI in `lib/widgets/`.
- Every new backend behaviour needs a pytest test. Every new UI flow needs at least a widget-test path.
- Before you finish: run `pytest` (with `RUN_HTTP_TESTS=1`), `flutter analyze` and `flutter test`, then record the results above.
- Commit messages follow Conventional Commits (`feat:`, `fix:`, `docs:` ...). Never commit `.venv`, the SQLite DB, `local-runtime.json` or anything in `.local-cache/`.

## Open work

- Report chapter 6: the usability survey (SUS), the same-case checker comparison and the physical Android phone test still need real data collection.
- The appendix D proposal references are marked VERIFY and need checking against real papers.
- The dataset and disease scope need supervisor approval. The template dataset gives near-perfect CV scores, so report them with that caveat.
- Firebase is not connected to a live project (optional).
- The Android APK has not been rebuilt for the redesigned UI (`flutter build apk --release` in `mobile/`; needs the Android SDK).

## Change log

- 2026-11-29 — Setup script fix: the Python probe has no double quotes (Windows PowerShell 5.1 strips them), and an existing `.venv` is reused. Verified: setup ran end to end and started the API and web app. README gained the one-click section — scripts/Setup-SympCare.ps1, README.md
- 2026-11-29 — Added AGENTS.md/CLAUDE.md, one-click `Setup-SympCare.cmd` and `Run-SympCare.cmd` — AGENTS.md, CLAUDE.md, Setup-SympCare.cmd, Run-SympCare.cmd, Launch-All.cmd, scripts/Setup-SympCare.ps1, scripts/Run-SympCare.ps1
- 2026-11-29 — Code-review fixes: history matching (whole words, negation), API error messages, feedback dropdown, auth sync, unknown-level colour, Firebase history fields — backend/personalization.py, rules.json, firebase_store.py, mobile/lib/api.dart, core/*, screens/feedback_form.dart
- 2026-11-29 — Full Flutter redesign (glass, Outfit, 3D orb, scroll motion) split into core/widgets/screens; personalisation, plain explanations, feedback, performance page, readable LIME, rules.json; removed the synthetic demo engine — backend/*, mobile/lib/*, database/*
- 2026-11-29 — Initial import pushed to GitHub (`mohsinali373/SympCare`, branch `main`)
