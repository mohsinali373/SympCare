ALTER TABLE symptoms ADD COLUMN category TEXT NOT NULL DEFAULT 'General';
ALTER TABLE symptoms ADD COLUMN description TEXT NOT NULL DEFAULT '';
ALTER TABLE symptoms ADD COLUMN severity_weight INTEGER CHECK(severity_weight IS NULL OR severity_weight BETWEEN 1 AND 10);
ALTER TABLE symptoms ADD COLUMN active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1));
