ALTER TABLE users ADD COLUMN age INTEGER CHECK(age IS NULL OR age BETWEEN 18 AND 120);
ALTER TABLE users ADD COLUMN gender TEXT NOT NULL DEFAULT 'Prefer not to say';
ALTER TABLE users ADD COLUMN medical_history TEXT NOT NULL DEFAULT '';
ALTER TABLE assessments ADD COLUMN context_json TEXT NOT NULL DEFAULT '{}';
CREATE TABLE guidance(id TEXT PRIMARY KEY, title TEXT NOT NULL, diet_json TEXT NOT NULL CHECK(json_valid(diet_json)), precautions_json TEXT NOT NULL CHECK(json_valid(precautions_json)), source_url TEXT NOT NULL, review_status TEXT NOT NULL, checked_on TEXT NOT NULL);
