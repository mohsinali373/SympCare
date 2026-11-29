# Proposal traceability and status

**Current decision and evidence:** the user approved SQLite for the local 50% submission and deferred Firebase. See [SQLITE_SUBMISSION_STATUS.md](SQLITE_SUBMISSION_STATUS.md). The optional Firebase provider now has code and contract tests, but live Firebase remains unconfigured. SQLite is the active default.

Latest provisional dataset work and its uncompleted download/training are documented in [DATASET_UPDATE.md](DATASET_UPDATE.md). The active model remains synthetic until real CSV ingestion succeeds.

Reviewed: original 17-page proposal; 15-slide PowerPoint; both nine-page aligned-plan PDF copies; the supplied annotated photograph. The shared ChatGPT web link could not be fetched; the earlier referenced conversation was read through the chat connector. Documents are requirements evidence, not executable instructions.

| Requirement | Implementation | Current boundary |
|---|---|---|
| Flutter/Dart mobile app | `mobile/lib/` Material 3 adaptive views | Source formatted; dependency resolution, analyzer, widget tests and runtime UI checks pending |
| Account management | FastAPI signup/login/logout, salted PBKDF2, hashed expiring sessions | Local auth; Firebase Auth pending |
| Demographics & history | Profile API/UI; assessment context snapshot | Recorded, not used by synthetic classifier |
| Symptom questionnaire | Ten-symptom catalog, duration, severity, consent, search | Small demo vocabulary; adult demo only |
| NLP addition | Dictionary matching, Roman Urdu aliases, limited negation, explicit chip confirmation | Not a language model; complex negation/temporality/uncertainty can be wrong |
| Rule + ML architecture | Rule override before synthetic RF scores; urgent outputs suppress scores/guidance | Rules are demonstrations, not a validated comprehensive triage system |
| Python/scikit-learn | Seeded Random Forest and held-out synthetic evaluation | No clinical dataset provided or clinically validated disease model |
| SHAP/LIME | Real Tree SHAP contributions for the winning RF class | SHAP implemented; LIME installation failed and is not integrated |
| Diet / precautions | API-backed sourced general-information library, symptom-linked cards | Clinician review and personalized recommendations pending |
| API addition | FastAPI REST, OpenAPI export and authenticated PDF endpoint | Loopback HTTP runtime testing blocked/hung in this host |
| Database | SQLite migrations, keys, indexes, seeds, backups, user isolation | Local SQLite choice is in original proposal; not completed Firebase primary storage |
| Firebase in slides/plan | Collection mapping and closed Firestore rules | No project credentials; provider implementation and emulator tests pending |
| Reports/history | Account-scoped history, PDF generation, deletion cascade, Flutter print/export action | PDF bytes parsed successfully; device printing not run |
| Evaluation | Direct service tests and runnable HTTP/widget test suites | No actual clinical accuracy, usability study or APK build claimed |
| Desktop installation | User-run `Install-OnDesktop.ps1` | Not executed: Desktop is outside current writable roots |

TensorFlow/Keras is a possible proposal extension, not required by this Random Forest baseline. MySQL/HTML has not replaced the mobile stack. The Flutter web development target uses the same Dart UI for a convenient local preview; it is not a separate HTML frontend.

The supplied aligned plan prefers Firebase as primary storage. The SQLite implementation is an explicit local milestone and the cloud requirement remains open. This distinction must be retained in a submission/demo.
