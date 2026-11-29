# SympCare FYP — local implementation milestone

**Runtime repair/update:** unexplained HTTP hangs are now diagnosed as host loopback socket denial (`WinError 10013`); Flutter hosts also fail DNS. Startup/tests now stop promptly with exact diagnostics. In a normal authorized terminal, `Complete-Local-Setup.cmd` runs the full local setup/HTTP tests/Flutter checks/web build sequence. It has not completed in this restricted host. See [root-cause evidence](docs/RUNTIME_ROOT_CAUSE.md).

**Current user-approved submission choice: SQLite.** Firebase is optional future configuration and does not block the local 50% milestone. A provider implementation and contract tests now exist in `backend/firebase_store.py`; no real Firebase project is configured. The remaining sign-off issue is running/verifying Flutter and the complete HTTP/UI flow, not Firebase setup. See `docs/SQLITE_SUBMISSION_STATUS.md` for the latest detailed test evidence.

**50% frontend/database update:** dashboard/theme, symptom categories, phone sign-in ordering, platform sources and user-flow tests have been added. [Milestone acceptance evidence](docs/MILESTONE_50.md) records what is implemented and what still needs runtime sign-off. The 50% milestone is not yet verified complete because Flutter artifact downloads remain blocked.

**Latest dataset update:** the requested Kaggle source is configured as **Provisional — Pending Supervisor Approval**. Download is blocked, so no Kaggle training/accuracy is claimed. Configurable preprocessing/training, SHAP/LIME interfaces and disease-content integration are implemented and tested with software fixtures. Follow [dataset setup](dataset/README.md) and see [the update status](docs/DATASET_UPDATE.md). Earlier synthetic-model evidence below remains explicitly synthetic.

Flutter/Dart mobile interface + Python/FastAPI + scikit-learn Random Forest + real Tree SHAP explanations + SQLite. The original proposal, presentation, both supplied development-plan PDFs and supervisor photo informed this work. NLP, diet, precautions and API modules are included. See [requirements traceability](docs/REQUIREMENTS.md).

**This is a partially verified educational prototype, not a finished clinical app.** Backend service tests pass; Flutter runtime, HTTP integration and device builds are not yet verified. The model learns generated examples, not real patients. It returns illustrative pattern scores, explicitly not disease risk. Firebase is not connected. Do not present this package as the completed final project.

## What is implemented

- Flutter login/signup, adaptive dashboard, symptom search/chips, free-text matching confirmation, severity/duration, adult consent, profile, results, SHAP bars, guidance library, history, PDF export action and deletion.
- FastAPI account/session/profile/catalog/NLP/assessment/history/report endpoints; OpenAPI snapshot in `docs/openapi.json`.
- SQLite file under `database/`, atomic versioned migrations, foreign keys, indexes, repeatable catalog/guidance seeds, historical report/context snapshots, integrity checks and consistent backup command.
- Synthetic Random Forest trained on 600 generated rows with 150 held-out generated rows; reproducible evaluation in `ml/`. Real Tree SHAP explanations reconstruct the leading class output. The API deterministically rebuilds the same model at startup; the exported joblib is a research artifact, not loaded from untrusted paths.
- General diet/precaution information with NHS source URLs and an explicit pending clinician-review label. No personalized treatment or medication recommendations.
- Firebase collection mapping and deny-all starter rules; actual Firebase Auth/Firestore repository and deployment remain unfinished.

## Current machine and Desktop location

The project currently lives in this chat's `outputs/SympCare` folder. **It has not been copied to Desktop** because Desktop is outside the current allowed write locations. The installed UI skill is at the user's Codex skills folder and was used for design/accessibility guidance. Its reviewed source revision is `713eef51b04efc98d6fa565323b495f7c9c89fd4`.

To copy from a normal PowerShell terminal, run the included `Install-OnDesktop.ps1`. It creates `Desktop/SympCare-FYP` and refuses to overwrite an existing folder. Open that folder in VS Code. This script was prepared but not executed here.

`local-runtime.json` points to the portable Python and Flutter SDK downloaded into this chat's workspace. Python packages are installed there. Flutter reports 3.47.9 with Dart 3.13.7. These are local paths: moving or deleting this chat workspace breaks them. For a standalone installation on another machine, remove this configuration and install Python 3.12 + Flutter stable normally.

## Start and finish setup

Open PowerShell in the project folder. Scripts do not change your execution policy; if your system blocks scripts, follow your institution's approved policy or run the equivalent commands manually.

1. `./scripts/Setup-Backend.ps1` installs requirements and initializes/seeds the database. The current workspace runtime already has these dependencies and database.
2. `./scripts/Start-Backend.ps1` starts the API at `http://127.0.0.1:8000`; interactive API documentation is at `/docs`.
3. `./scripts/Setup-Mobile.ps1` generates the official Android/web scaffolding in a separate staging folder, copies only platform files, enables HTTP only for Android debug, downloads Flutter packages, then runs analyzer and widget tests. It preserves the Dart application sources. **This step needs working internet and is not completed here.**
4. In a second terminal, `./scripts/Start-Mobile.ps1` starts the same Flutter app as a web preview at `http://127.0.0.1:8080`. Or use `./scripts/Start-Mobile.ps1 -Target android` with an Android emulator and Android SDK installed.
5. Create an account with a fictional email and a password of 10+ characters. No shared default credentials are shipped. For optional sample data, set `SYMPC_DEMO_PASSWORD` and run `python backend/manage.py seed-demo` using the configured Python.

Android emulator API URL is `http://10.0.2.2:8000`. Physical devices need a separately configured reachable backend and secure networking; the supplied launcher binds only to loopback and does not open the firewall. Production requires HTTPS. This host has no confirmed Android SDK/emulator or APK build.

The two `.cmd` launchers call the corresponding PowerShell launch scripts; they do not install missing mobile artifacts automatically.

## Validation evidence

Direct service tests cover credential hashing, sessions, profile validation, account isolation, history/deletion cascade, NLP negation, urgent-rule precedence, consent/input validation, SHAP additivity, PDF parsing, migration idempotency and rollback, foreign keys and OpenAPI generation. See `docs/STATUS.md` for exact results.

Run `./scripts/Test-Backend.ps1`. On a host where the HTTP test client works, run `./scripts/Test-Backend.ps1 -IncludeHttp` to also execute the five HTTP integration tests. Those tests were skipped in the final local run after both TestClient and an asyncio transport probe hung on this restricted host. They are not counted as passing.

Run `python ml/evaluate_demo.py` to reproduce synthetic metrics and the demonstration model artifact. These metrics must never be used as evidence of clinical accuracy. Run `python backend/manage.py check` for database integrity or `backup` for a consistent database backup. Use the configured portable Python path or your virtual environment for these commands.

## Required before final submission

Complete Flutter dependency resolution, static analysis, widget/device/accessibility checks and API integration tests; connect an authorized Firebase project; obtain a licensed, appropriate real dataset and freeze disease scope; train/compare models, measure held-out performance and calibration, assess fairness; implement richer NLP; get clinician review of rules and guidance; test usability and exports on real devices; configure production authentication, privacy and deployment. Demographics are currently recorded but do not personalize model output. Offline mobile SQLite synchronization is not implemented.

Diet/precaution information was adapted from [NHS common cold](https://www.nhs.uk/conditions/common-cold/), [diarrhoea and vomiting](https://www.nhs.uk/symptoms/diarrhoea-and-vomiting/) and [headaches](https://www.nhs.uk/symptoms/headaches/), checked 3 November 2026. These sources do not validate this project's model or triage rules.
