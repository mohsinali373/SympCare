CREATE TABLE users(id TEXT PRIMARY KEY, email TEXT NOT NULL UNIQUE COLLATE NOCASE, name TEXT NOT NULL, password_hash TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE sessions(token_hash TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, expires_at INTEGER NOT NULL);
CREATE TABLE symptoms(id TEXT PRIMARY KEY, label TEXT NOT NULL UNIQUE, aliases TEXT NOT NULL);
CREATE TABLE assessments(id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, duration_days INTEGER NOT NULL CHECK(duration_days BETWEEN 0 AND 365), severity INTEGER NOT NULL CHECK(severity BETWEEN 1 AND 5), report_json TEXT NOT NULL CHECK(json_valid(report_json)));
CREATE TABLE assessment_symptoms(assessment_id TEXT NOT NULL REFERENCES assessments(id) ON DELETE CASCADE, symptom_id TEXT NOT NULL REFERENCES symptoms(id), PRIMARY KEY(assessment_id,symptom_id));
CREATE INDEX idx_assessments_user_date ON assessments(user_id,created_at DESC);
CREATE INDEX idx_sessions_expiry ON sessions(expires_at);
