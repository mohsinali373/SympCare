# SympCare — AI-powered mobile symptom checker with explainable ML

NUML Final Year Project. A Flutter app and a FastAPI backend that turn self-reported symptoms into an explained, personalised and saved assessment.

**Status:** research prototype. It is not a diagnosis tool and has no clinical validation. The model is trained on the provisional Kaggle dataset `itachi9604/disease-symptom-description-dataset` (five classes: Allergy, Common Cold, GERD, Gastroenteritis, Migraine). That dataset is still *pending supervisor approval*.

## Proposal modules and where they live

| Proposal module | Implementation |
|---|---|
| User input (symptoms, demographics, history) | Flutter assessment flow and profile; `/symptoms`, `/me`, `/assessments` |
| Data preprocessing / feature engineering | `ml/pipeline.py`, `ml/train.py` (normalisation, aliases, de-duplication, binary symptom vectors, dataset severity weights) |
| ML prediction (RF, SVM, LR compared) | Random Forest in `backend/provisional.py`; comparison in `docs/final-report-work/evaluation_2a/` |
| Explainability (SHAP + LIME) | Tree SHAP per assessment; LIME on demand (`/assessments/{id}/lime`); plain-language summary in `backend/explain.py` |
| Personalised risk evaluation | `backend/personalization.py`: a transparent attention level built from age, medical history, severity, duration and symptom weights. Every factor is shown. |
| Result presentation | Report screen: attention level, closest patterns, SHAP diverging bars, LIME, disease notes, guidance, PDF export |
| Feedback and continuous learning (optional) | `/assessments/{id}/feedback`: usefulness, clarity and trust ratings plus an optional confirmed condition, stored for supervised retraining review. Aggregate with `python backend/manage.py feedback-summary`. |
| Performance reports | `/model/performance` and the in-app *Model performance* page (accuracy, precision, recall, F1, confusion matrix) |
| Database (Firebase / SQLite) | SQLite by default, with versioned migrations in `database/migrations/`. An optional Firebase provider exists in `backend/firebase_store.py`. |

All thresholds, labels, categories and personalisation weights live in `database/seeds/rules.json` and are served by `/rules`. Neither the app nor the API hard-codes them.

## Run locally (Windows)

**One click:** double-click `Setup-SympCare.cmd`. Here is what it does:

1. Installs Python with winget if it is missing.
2. Creates `.venv` and installs every Python dependency.
3. Prepares the database.
4. Downloads Flutter if it is needed and builds the web app.
5. Starts the API and the web app, and opens the browser.

On Git Bash, Linux or macOS run `./setup.sh` (then `./run.sh`). After that, `Run-SympCare.cmd` starts the app. `Setup-SympCare.cmd -Rebuild` rebuilds the UI after code changes. AI agents should read `AGENTS.md` first.

### Manual steps

Prerequisites: Python 3.11+ and, to rebuild the app, Flutter stable.

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend\requirements.txt -r ml\requirements-lime.txt
.\.venv\Scripts\python.exe backend\manage.py init
```

Start the API (terminal 1):

```powershell
.\.venv\Scripts\python.exe -m uvicorn app:app --app-dir backend --host 127.0.0.1 --port 8000
```

Build and serve the web app (terminal 2):

```powershell
cd mobile; flutter pub get; flutter build web --release; cd ..
.\.venv\Scripts\python.exe -m http.server 8080 --bind 127.0.0.1 --directory mobile\build\web
```

Open http://127.0.0.1:8080 and create an account with a fictional email and a password of 10 or more characters. API docs are at http://127.0.0.1:8000/docs. For Android, run `flutter build apk --release` in `mobile/` and set the API address under *Connection settings* on the sign-in screen (the emulator uses `http://10.0.2.2:8000`).

Optional environment variables: `SYMPC_DATABASE`, `SYMPC_RULES`, `SYMPC_SESSION_SECONDS`, `SYMPC_CORS_ORIGINS`, `SYMPC_STORAGE` (`sqlite` or `firebase`).

## Tests

```powershell
$env:RUN_HTTP_TESTS='1'; .\.venv\Scripts\python.exe -m pytest backend\tests -q
cd mobile; flutter analyze; flutter test
```

## Design

Flutter, Material 3, with the Outfit typeface (SIL OFL, bundled in `mobile/assets/fonts`). The palette is pine green on warm paper with a clay accent. Screens use frosted glass panels with 1px edges and layered shadows. A lightweight 3D "depth orb" (a perspective-projected point sphere) rotates with time, scroll and the pointer. Reveals are synced to the scroll position, cards tilt on hover, buttons give press feedback, and sections switch with fade-through transitions. All motion respects the system *reduce motion* setting.

## Known limits

- The dataset is a small template set (36 unique patterns after de-duplication), so near-perfect cross-validation scores do not mean accuracy on real patients.
- Personalisation is rule-based and transparent. The dataset has no demographic labels, so the classifier itself is symptoms-only.
- Usability survey, cross-checker comparison and physical-device testing (report chapter 6) still need real data collection.
