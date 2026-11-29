# SQLite local 50% submission — detailed verification report

**Latest diagnosis:** the previous HTTP timeout was traced to Windows socket access denial (`WinError 10013`), reproduced by a minimal Python loopback/socketpair probe without the app. Bounded startup/test checks now report that cause immediately. Flutter artifact/package DNS still fails. See [RUNTIME_ROOT_CAUSE.md](RUNTIME_ROOT_CAUSE.md) for changes and the one-command setup option. The newest HTTP suite is a prompt preflight failure, not a pass.

## Scope decision

The original proposal, page 11 section 6, lists **Firebase / SQLite**. It describes Firebase cloud storage and SQLite local/offline storage. A copy of that original page is retained as `proposal-database-page11.pdf` for direct verification. The later presentation/plan favored Firebase, but the user's latest explicit instruction approves **SQLite for the current local milestone** and defers Firebase. That instruction governs this delivery. SQLite here runs in the local Python backend; an offline mobile cache/synchronization feature is not implemented or claimed.

The 50% acceptance target is a complete database and working Flutter frontend with an account-to-report demonstration. Final clinical model validation is a later phase, and demo results must remain labeled. Source implementation alone does not establish a working frontend.

## Implemented local behavior

- Flutter/Dart: blue/white design system, original authentication emblem, responsive dashboard, signup/login and confirm-password validation, symptom search/categories/multiple selection, confirmed dictionary NLP suggestions, duration, 1–5 severity, adult consent, results/SHAP factors, guidance, history, profile update, report copy/export action and delete confirmation.
- Python/FastAPI: account registration/login/logout, expiring hashed sessions, profile validation, symptom/catalog/NLP endpoints, assessment persistence and account ownership checks, history/retrieval/deletion and dependency-free PDF bytes.
- SQLite: four atomic versioned migrations; users/sessions/symptoms/assessments/links/guidance/diseases/model registry; foreign keys, cascade deletion, indexes, report/context snapshots, stable seeds, integrity and backup commands.
- Local default: `SYMPC_STORAGE=sqlite` (also the default when unset). No Firebase packages, credentials or project are required for local mode.
- Optional future Firebase provider: code and local contract tests are present. It is not connected to a live project. Explicit Firebase mode does not silently fall back to SQLite.
- Kaggle pipeline/configuration and SHAP adapter are present, but Kaggle download remains unavailable. Active predictions use clearly labeled synthetic examples. No real Kaggle or clinical accuracy is claimed. Disease metadata tables remain empty until an actual dataset model is loaded.

## Checks actually executed

| Check | Actual outcome | Evidence |
|---|---|---|
| Full backend test collection in SQLite mode | **19 passed, 5 skipped**, one Starlette/httpx deprecation warning | `verification/service-tests.txt` |
| Direct SQLite/service tests | 9 of the passing tests cover account/profile/session behavior, ownership, assessment/report/PDF persistence, urgent override, NLP, validation, migrations/integrity/rollback and OpenAPI | `backend/tests/test_services.py` |
| Dataset/adapter tests | 6 passing tests use generated software fixtures, not the unavailable Kaggle CSVs | `backend/tests/test_pipeline.py` |
| Future Firebase provider contracts | 4 passing tests use a local fake store/Auth; no cloud deployment is tested | `backend/tests/test_firebase_store.py` |
| Explicit HTTP integration suite attempt | **Timed out after 35 seconds**, process stopped; no HTTP suite pass is claimed | `verification/http-tests.txt` |
| SQLite database integrity | `ok`; zero foreign-key issues | `verification/database-integrity.txt` |
| Python source compilation | Passed | `verification/python-compile.txt` |
| Dart parser/format verification | Passed with missing-lint-package warning; not static analysis/build | `verification/dart-format.txt` |
| Flutter analyzer attempt | Blocked before analysis: required artifact host lookup failed | `verification/flutter-analyze.txt` |
| Flutter widget/API-client/layout tests attempt | Blocked before tests: required artifact host lookup failed | `verification/flutter-tests.txt` |
| Earlier platform-source validation | Android XML and web manifest parsed; no APK/web build | Prior tool evidence; sources included |
| PowerShell setup/launch scripts | Parsed successfully; normal external terminal launch remains unverified | Sources and prior parser run |

Raw command outcomes and timings are in `verification/results.json`. Seven Flutter tests are prepared across the three test files (validation, workflow, three viewport sizes, two API-client cases), but **none is counted as executed/passed** by this report.

Current database: 0 users; 10 symptoms; 0 assessments; 0 assessment-symptom links; 3 sourced guidance entries; 0 diseases; 0 model-registry entries. There is no shared default password or patient record. Test users and test reports are confined to disposable test databases. `sample-assessment.pdf` is explicitly fictional/synthetic.

## What remains before verified 50% sign-off

1. Complete the official Flutter artifact/package downloads, then run `scripts/Setup-Mobile.ps1` until analyzer and widget tests pass. Current host lookup error is for `storage.googleapis.com`, including the required material-font artifact. This is an environment/dependency failure, not a passing UI check.
2. Run the HTTP integration suite successfully on a host where the test client completes: `scripts/Test-Backend.ps1 -IncludeHttp`. The restricted-host timeout must not be ignored.
3. Run the backend and Flutter app together. Verify real signup → dashboard → selected symptoms/NLP review → context/consent → result → persisted history → PDF export → profile update → logout/re-login → report retrieval/deletion. Check phone/tablet/landscape, keyboard, large text and accessibility. No running-app screenshot or successful APK is supplied yet.
4. Install/copy to Desktop only when that destination is writable or the user runs `Install-OnDesktop.ps1`. The workspace project exists; Desktop copying has not occurred.

**Conclusion: the local backend/database behavior is tested and the frontend source is implemented, but the complete 50% milestone is not verified finished. Firebase does not block it; Flutter runtime and HTTP/UI verification still do.** No clinical-model, Firebase-cloud or desktop-installation claim is made.

## Local launch sequence

In a normal PowerShell terminal with the needed runtime/network access:

```powershell
$env:SYMPC_STORAGE='sqlite'
./scripts/Setup-Backend.ps1
./scripts/Test-Backend.ps1 -IncludeHttp
./scripts/Setup-Mobile.ps1
./scripts/Start-Backend.ps1
```

Keep the backend terminal open, then run `./scripts/Start-Mobile.ps1` in a second terminal. Use the same project's configured Python/Flutter runtime or a normal Python 3.12/Flutter stable installation. The Flutter web preview is the same Dart interface, not a replacement HTML application.
