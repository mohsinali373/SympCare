# Provisional — Pending Supervisor Approval

Selected source: [itachi9604 / Disease Symptom Prediction on Kaggle](https://www.kaggle.com/datasets/itachi9604/disease-symptom-description-dataset).

**Actual status: the download was blocked. The four CSVs have not been downloaded or inspected in this session. No model was trained on this dataset and no Kaggle accuracy is reported.** `DOWNLOAD_STATUS.json` records that state. Software tests use tiny generated, explicitly named fixtures under temporary test directories; they are never placed in `raw/` or activated as the application model.

## Folder layout

- `raw/`: original ZIP/CSV inputs; do not edit source values in place.
- `config.json`: source ID/URL, raw/processed/artifact locations, candidate classes, split seed and Random Forest settings.
- `aliases.json`: reviewed-by-developer spelling/phrase aliases; supervisor/domain review is still pending. Generic fever is deliberately not mapped to high fever, and sore throat is not assumed identical to throat irritation.
- `processed/`: generated inspection report, encoded matrix, feature order and split indices after successful ingestion.
- `../ml/artifacts/provisional/`: trained model, checksum manifest and internal evaluation, only created after successful validation/training.

## Download and inspect

In normal PowerShell with internet access, run `./scripts/Prepare-Dataset.ps1 -InspectOnly` from the project root. Or download the official ZIP in your browser and run:

```powershell
./scripts/Prepare-Dataset.ps1 -Archive 'C:\path\to\official-kaggle-download.zip' -InspectOnly
```

Expected CSV names (case insensitive): `dataset.csv`, `symptom_Description.csv`, `symptom_precaution.csv`, `Symptom-severity.csv`. The downloader extracts only these whitelisted basenames and ignores executable/archive scripts. It caps download/uncompressed size and rejects missing/duplicate files. It never runs content from Kaggle. If Kaggle requests sign-in, use its normal authenticated website download; do not put credentials in source code.

The inspection records file hashes, observed rows/classes, scope exclusions, unique symptom-pattern counts, duplicates removed, vocabulary, supporting-file coverage and missing severity weights. Licensing/provenance must be verified on the actual Kaggle listing/download before redistribution or final use. Selection by the user is not supervisor or clinical approval.

## Train and activate

After inspection, run `./scripts/Prepare-Dataset.ps1 -SkipDownload`. Restart the backend. `/model` then reports `mode: provisional_dataset`, the model fingerprint and the exact provisional status. Without an artifact, `/model` explicitly reports the synthetic fallback and `trained: false` for the provisional dataset. Corrupt/incompatible existing artifacts fail startup rather than silently falling back.

The training pipeline uses CSV symptoms as binary multi-hot features. The symptom severity CSV is inspected and retained as metadata; it is not confused with a user's self-reported severity or treated as a validated clinical weighting system. Disease descriptions/precautions join by normalized disease name. Missing scoped descriptions/precautions, absent classes, conflicting labels and insufficient unique patterns stop training.

Exact symptom vectors are deduplicated **before** the stratified split. Saved train/test indices do not share those vectors. Patient-level independence cannot be established from these files, and related symptom templates can still inflate performance. Evaluation includes actual internal accuracy, per-class precision/recall/F1, confusion matrix and log loss only after a successful real-data run. No calibration or clinical validity is claimed. There is no verified healthy-control class or open-world differential diagnosis.

The candidate scope is **Common Cold, Migraine, GERD, Allergy and Gastroenteritis**. These are tentative labels to check against actual CSV coverage, not confirmed available classes. `config.json` can change the scope without redesigning the app; an empty list selects all observed classes. A single disease without appropriate negative/control examples would not support a meaningful supervised disease classifier. A five-class prototype is a more honest manageable starting point; the supervisor must approve it.

To replace the dataset, retain the old raw files/artifacts for reproducibility, set a new raw/artifact directory or `SYMPC_DATASET_CONFIG`, provide the same adapter columns (or update `ml/pipeline.py`), inspect/train and restart. Feature order, symptom catalog, classes, descriptions and precautions come from the artifact. The API/Flutter contracts remain the same. Historical reports retain their original model/version/content.

## SHAP, LIME and content boundaries

Tree SHAP operates on the trained Random Forest, with additivity tested using software fixtures. Optional LIME code is in `backend/provisional.py`; install `ml/requirements-lime.txt` after setuptools/wheel in a suitable environment. LIME is not installed or runtime-verified here; missing LIME returns an explicit service-unavailable response. `/assessments/{id}/lime` requires a non-urgent report from the same active model version.

The CSVs do not establish a validated diet plan. Existing sourced general diet/hydration information remains separate. Dataset disease descriptions and precautions display as **unreviewed source notes**, not approved treatment instructions. All active predictions, dataset records and exports retain the provisional/clinical-validation notices. Firebase remains unconfigured; local SQLite receives active disease metadata when a real artifact is available.

Only load artifacts generated by your own inspected `ml/train.py` run. Joblib is pickle-based; hashes protect against accidental mismatches, not malicious replacement of both model and manifest. Never load a downloaded model/joblib file.
