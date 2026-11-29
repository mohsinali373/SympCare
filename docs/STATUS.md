# Actual status — 3 November 2026

**Latest user decision:** SQLite is approved for the 50% milestone; Firebase is optional future work. See [SQLITE_SUBMISSION_STATUS.md](SQLITE_SUBMISSION_STATUS.md) and `verification/` for the latest actual checks. The Firebase provider now has code and local contract tests; it is not connected to a live project.

**50% milestone pass:** see [MILESTONE_50.md](MILESTONE_50.md) for the redesigned Flutter UI, platform sources, new tests and the exact remaining runtime blocker. Four SQLite migrations are now applied. Current test evidence is in `milestone-test-results.txt`.

**Latest:** see [dataset update](DATASET_UPDATE.md). Kaggle source selection is now configured; actual CSV download/inspection/training remains blocked. The active model remains the clearly labeled synthetic fallback. Additional preprocessing/adapter tests use software fixtures and are reported separately.

## Completed locally

- Original proposal and presentation extracted; both aligned-plan PDFs read; supplied supervisor photo inspected in chat.
- Requested UI skill source inspected and installed; local search tools used for visual direction and Flutter guidance. No remote npm or shell install scripts executed. The bundled local skill-installer performed installation.
- Portable Python 3.12.10 downloaded into workspace. FastAPI, uvicorn, scikit-learn, SHAP, pytest, httpx, pypdf and document readers installed. LIME package build failed; SHAP is the implemented XAI choice.
- Official Flutter SDK downloaded/initialized: Flutter 3.47.9 / Dart 3.13.7. Flutter is not installed system-wide or added to PATH.
- SQLite initialized: 0 users, 10 symptoms, 0 assessments, 3 guidance entries; integrity `ok`, 0 foreign-key issues. No patient records or default password included.
- Backend direct service tests passed. HTTP test suite exists but is skipped by default. Actual final test count is recorded in `test-results.txt`.
- Dart source parser/formatter ran successfully. This does not replace Flutter analysis or compilation.
- OpenAPI exported; synthetic evaluation/model artifact generated. Sample PDF is generated and parsed with pypdf.

## Not completed or verified

- Desktop copy and VS Code opening: current filesystem grant does not include Desktop, and no GUI operation was performed.
- Flutter Android/web scaffolding generation failed while downloading required artifacts from Google storage due to host lookup/network restrictions. `Setup-Mobile.ps1` performs that step later without overwriting application Dart files.
- Flutter pub get, analyzer, widget tests, visual/runtime inspection, Android SDK/emulator and APK build: not run successfully.
- Live backend and mobile-to-API operation: not verified. HTTP TestClient and asyncio probes hung in this host and were stopped. No server is intentionally left running.
- Firebase Auth/Firestore: not configured; no credentials/project access supplied. Included rules deny direct access; this is not an active cloud database.
- Real clinical disease model, clinical validation/calibration, personalization, full NLP, clinician content review and usability evaluation remain incomplete.

## Design choices

The UI skill's generated marketing layout was a poor fit for an assessment app. Its cyan/green palette, readable typography principles, labeled controls, safe-area, responsive layout and touch-target guidance informed the Flutter implementation. Marketing testimonials and low-contrast embossed controls were not used. The app uses platform fonts to avoid remote font dependencies. Visual polish is implemented in source but not visually tested.

The original proposal permits SQLite, so the local implementation uses it. The slides and aligned plan favor Firebase primary storage, which remains a visible pending requirement rather than a silent substitution. No HTML/MySQL replacement was introduced.
