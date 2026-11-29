# SympCare Database Architecture & Data Dictionary (SQLite)

This document describes the verified SQLite database structure for the SympCare FYP local 50% milestone.

**Database File:** `database/sympcare.sqlite3`  
**Storage Engine:** SQLite 3 (WAL journal mode, foreign key enforcement enabled)  
**Configuration Flag:** `SYMPC_STORAGE=sqlite` (default)

---

## Entity-Relationship Diagram

```mermaid
erDiagram
    USERS ||--o{ SESSIONS : "has"
    USERS ||--o{ ASSESSMENTS : "creates"
    ASSESSMENTS ||--|{ ASSESSMENT_SYMPTOMS : "links"
    SYMPTOMS ||--o{ ASSESSMENT_SYMPTOMS : "referenced_in"
    DISEASES ||--o{ MODEL_REGISTRY : "scoped_in"

    USERS {
        TEXT id PK "UUID string"
        TEXT email UK "Unique, NOCASE collation"
        TEXT name "Full name (1-80 chars)"
        TEXT password_hash "PBKDF2-HMAC-SHA256 hashed password with salt"
        INTEGER age "18-120 adult range (nullable)"
        TEXT gender "Prefer not to say / Female / Male / Other"
        TEXT medical_history "User-provided contextual history"
        TEXT created_at "ISO-8601 UTC timestamp"
    }

    SESSIONS {
        TEXT token_hash PK "SHA-256 hash of bearer token"
        TEXT user_id FK "References users(id) ON DELETE CASCADE"
        INTEGER expires_at "Epoch timestamp (8 hours lifetime)"
    }

    SYMPTOMS {
        TEXT id PK "Canonical symptom slug"
        TEXT label "Human-readable label"
        TEXT aliases "Pipe-separated aliases/synonyms"
        TEXT category "UI category (Breathing, Digestive, etc.)"
        TEXT description "Explanatory text"
        INTEGER severity_weight "1-10 clinical weight from dataset"
        INTEGER active "1 = active in catalog, 0 = deprecated"
    }

    ASSESSMENTS {
        TEXT id PK "UUID string"
        TEXT user_id FK "References users(id) ON DELETE CASCADE"
        TEXT created_at "ISO-8601 UTC timestamp"
        INTEGER duration_days "0-365 days range check"
        INTEGER severity "1-5 intensity scale"
        TEXT context_json "Snapshot of user demographics at assessment time"
        TEXT report_json "Complete immutable report payload with predictions and SHAP"
    }

    ASSESSMENT_SYMPTOMS {
        TEXT assessment_id PK,FK "References assessments(id) ON DELETE CASCADE"
        TEXT symptom_id PK,FK "References symptoms(id)"
    }

    GUIDANCE {
        TEXT id PK "Guidance slug (respiratory, digestive, headache)"
        TEXT title "Section title"
        TEXT diet_json "JSON array of sourced diet suggestions"
        TEXT precautions_json "JSON array of precautions"
        TEXT source_url "Official source link (e.g. NHS UK)"
        TEXT review_status "Clinician review pending disclaimer"
        TEXT checked_on "Date checked"
    }

    DISEASES {
        TEXT id PK "Hex hash (16 chars)"
        TEXT name UK "Disease title (e.g. Common Cold, Migraine)"
        TEXT description "Disease description from dataset"
        TEXT precautions_json "JSON array of dataset precautions"
        TEXT source_url "Dataset provenance URL"
        TEXT dataset_status "Provisional — Pending Supervisor Approval"
        TEXT model_version "Version string of trained model"
    }

    MODEL_REGISTRY {
        TEXT version PK "Model version identifier"
        TEXT mode "provisional_dataset / synthetic_demo"
        TEXT dataset_status "Provisional — Pending Supervisor Approval"
        TEXT metadata_json "Full training metadata, hyperparameters, metrics"
        TEXT loaded_at "Timestamp model was initialized"
    }
```

---

## Data Dictionary

### 1. `users` Table
Stores user profile information with strong password hashing and input constraints.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `TEXT` | `PRIMARY KEY` | UUIDv4 string identifier |
| `email` | `TEXT` | `NOT NULL UNIQUE COLLATE NOCASE` | Validated email address |
| `name` | `TEXT` | `NOT NULL` | Display name (1–80 characters) |
| `password_hash` | `TEXT` | `NOT NULL` | 100,000-iteration PBKDF2-HMAC-SHA256 hex string with salt |
| `age` | `INTEGER` | `CHECK(age IS NULL OR age BETWEEN 18 AND 120)` | Adult self-reported age |
| `gender` | `TEXT` | `NOT NULL DEFAULT 'Prefer not to say'` | Gender option |
| `medical_history` | `TEXT` | `NOT NULL DEFAULT ''` | Relevant self-reported medical background |
| `created_at` | `TEXT` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Account creation UTC timestamp |

### 2. `sessions` Table
Stores authenticated server-side sessions with cryptographic token hashing and automatic expiry.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `token_hash` | `TEXT` | `PRIMARY KEY` | SHA-256 hash of the bearer token; plain tokens are never stored |
| `user_id` | `TEXT` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | Associated account owner |
| `expires_at` | `INTEGER` | `NOT NULL` | Expiration unix epoch; index `idx_sessions_expiry` accelerates cleanup |

### 3. `symptoms` Table
Master catalog of supported clinical and self-reported symptoms.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `TEXT` | `PRIMARY KEY` | Canonical slug (e.g., `high_fever`, `cough`, `fatigue`) |
| `label` | `TEXT` | `NOT NULL UNIQUE` | UI display label |
| `aliases` | `TEXT` | `NOT NULL` | Synonyms, common terms, and Urdu/Roman transliterations (e.g. `khansi`, `thakan`, `sar dard`) |
| `category` | `TEXT` | `NOT NULL DEFAULT 'General'` | UI grouping (`Breathing & chest`, `Digestive`, `Head & throat`, `General`) |
| `description` | `TEXT` | `NOT NULL DEFAULT ''` | Layman symptom explanation |
| `severity_weight` | `INTEGER` | `CHECK(severity_weight IS NULL OR severity_weight BETWEEN 1 AND 10)` | Weight derived from `symptom-severity.csv` |
| `active` | `INTEGER` | `NOT NULL DEFAULT 1 CHECK(active IN (0,1))` | Catalog activation flag |

### 4. `assessments` Table
Immutable historical record of completed symptom assessments.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `TEXT` | `PRIMARY KEY` | Unique assessment UUIDv4 |
| `user_id` | `TEXT` | `NOT NULL REFERENCES users(id) ON DELETE CASCADE` | Account ownership |
| `created_at` | `TEXT` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Assessment timestamp |
| `duration_days` | `INTEGER` | `NOT NULL CHECK(duration_days BETWEEN 0 AND 365)` | Reported duration of symptoms |
| `severity` | `INTEGER` | `NOT NULL CHECK(severity BETWEEN 1 AND 5)` | Subjective severity score |
| `context_json` | `TEXT` | `NOT NULL DEFAULT '{}'` | Point-in-time snapshot of user context (age, gender, history) |
| `report_json` | `TEXT` | `NOT NULL CHECK(json_valid(report_json))` | Complete report payload, model predictions, SHAP contributions, and triage |

### 5. `assessment_symptoms` Table
Composite join table enforcing relational integrity between assessments and symptoms.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `assessment_id` | `TEXT` | `NOT NULL REFERENCES assessments(id) ON DELETE CASCADE` | Assessment reference |
| `symptom_id` | `TEXT` | `NOT NULL REFERENCES symptoms(id)` | Master catalog symptom reference |

### 6. `guidance` Table
Curated, sourced dietary advice and general care guidance.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `TEXT` | `PRIMARY KEY` | Guidance category key |
| `title` | `TEXT` | `NOT NULL` | Section title |
| `diet_json` | `TEXT` | `NOT NULL CHECK(json_valid(diet_json))` | JSON array of dietary recommendations |
| `precautions_json` | `TEXT` | `NOT NULL CHECK(json_valid(precautions_json))` | JSON array of general precautions |
| `source_url` | `TEXT` | `NOT NULL` | External citation URL (e.g. NHS UK) |
| `review_status` | `TEXT` | `NOT NULL` | Clinical review disclaimer |
| `checked_on` | `TEXT` | `NOT NULL` | Date sourced |

### 7. `diseases` Table
Knowledge base of diseases within model scope populated from inspected dataset files.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | `TEXT` | `PRIMARY KEY` | 16-character SHA-256 hash |
| `name` | `TEXT` | `NOT NULL UNIQUE` | Official condition name |
| `description` | `TEXT` | `NOT NULL` | Disease description from `symptom_description.csv` |
| `precautions_json` | `TEXT` | `NOT NULL CHECK(json_valid(precautions_json))` | Unreviewed precautions from `symptom_precaution.csv` |
| `source_url` | `TEXT` | `NOT NULL` | Dataset repository link |
| `dataset_status` | `TEXT` | `NOT NULL` | "Provisional — Pending Supervisor Approval" |
| `model_version` | `TEXT` | `NOT NULL` | Trained model identifier |

### 8. `model_registry` Table
Audit trail of active and historical machine learning models.

| Column | Type | Constraints | Description |
|---|---|---|---|
| `version` | `TEXT` | `PRIMARY KEY` | Unique version fingerprint (e.g., `rf-kaggle-provisional-2a55f2c8975f`) |
| `mode` | `TEXT` | `NOT NULL` | `provisional_dataset` or `synthetic_demo` |
| `dataset_status` | `TEXT` | `NOT NULL` | Regulatory status label |
| `metadata_json` | `TEXT` | `NOT NULL CHECK(json_valid(metadata_json))` | JSON object with training metadata, hyperparameters, metrics |
| `loaded_at` | `TEXT` | `NOT NULL DEFAULT CURRENT_TIMESTAMP` | Registration timestamp |

---

## Database Migration Architecture

The migration runner in `backend/app.py` (`migrate()`) executes all `.sql` files in `database/migrations/` sequentially within an atomic immediate transaction (`PRAGMA journal_mode=WAL; BEGIN IMMEDIATE`):
1. `001_initial.sql`: Users, sessions, symptoms catalog, assessments, assessment_symptoms, indexes.
2. `002_profiles_guidance.sql`: Extended user profile fields (`age`, `gender`, `medical_history`), context JSON in assessments, guidance table.
3. `003_dataset_catalog.sql`: `diseases` knowledge base and `model_registry` audit tables.
4. `004_symptom_metadata.sql`: Symptom categories, severity weights, and active flags.

### Integrity & Safety Features:
- **Foreign Key Enforcement:** Enabled on every connection via `PRAGMA foreign_keys=ON;`.
- **Cascade Deletion:** Deleting a user safely cascades to delete sessions, assessments, and assessment-symptom linkages without leaving orphaned records.
- **Rollback on Error:** Any failure in a migration script triggers an immediate transaction rollback, preserving schema consistency.
- **Zero Real Patient Data:** Database holds only fictional demonstration records. Disposable test databases are used during test suites.
- **Consistent Backup Command:** `python backend/manage.py backup` uses SQLite's native online backup API (`sqlite3.backup`) to create timestamped snapshot backups without blocking transactions.
