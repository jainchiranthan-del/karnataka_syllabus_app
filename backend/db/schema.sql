CREATE TABLE IF NOT EXISTS grades (
  id INTEGER PRIMARY KEY,
  display_name TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS subjects (
  id TEXT PRIMARY KEY,
  grade_id INTEGER NOT NULL REFERENCES grades(id),
  display_name TEXT NOT NULL,
  UNIQUE (grade_id, display_name)
);

CREATE TABLE IF NOT EXISTS chapters (
  id TEXT PRIMARY KEY,
  subject_id TEXT NOT NULL REFERENCES subjects(id),
  display_name TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS concepts (
  concept_id TEXT PRIMARY KEY,
  grade_id INTEGER NOT NULL REFERENCES grades(id),
  subject_id TEXT NOT NULL REFERENCES subjects(id),
  chapter_id TEXT NOT NULL REFERENCES chapters(id),
  display_name TEXT NOT NULL,
  difficulty TEXT NOT NULL,
  review_status TEXT NOT NULL,
  source_reference TEXT NOT NULL,
  CHECK (concept_id LIKE '%|%|%|%')
);

CREATE TABLE IF NOT EXISTS questions (
  question_id TEXT PRIMARY KEY,
  concept_id TEXT REFERENCES concepts(concept_id),
  question_text TEXT NOT NULL,
  options JSONB NOT NULL,
  correct_answer TEXT NOT NULL,
  difficulty TEXT NOT NULL,
  source_reference TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS learning_resources (
  resource_id TEXT PRIMARY KEY,
  concept_id TEXT REFERENCES concepts(concept_id),
  chapter_id TEXT REFERENCES chapters(id),
  resource_type TEXT NOT NULL,
  title TEXT NOT NULL,
  uri TEXT NOT NULL,
  metadata JSONB NOT NULL DEFAULT '{}'::jsonb
);

CREATE INDEX IF NOT EXISTS concepts_chapter_id_idx ON concepts(chapter_id);
CREATE INDEX IF NOT EXISTS questions_concept_id_idx ON questions(concept_id);
CREATE INDEX IF NOT EXISTS resources_concept_id_idx ON learning_resources(concept_id);

CREATE TABLE IF NOT EXISTS students (
  id UUID PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  grade TEXT NOT NULL CHECK (grade ~* '^(6|7|8|9|10)'),
  password_hash TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS auth_sessions (
  token_hash TEXT PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  revoked_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS auth_sessions_student_id_idx ON auth_sessions(student_id);
CREATE INDEX IF NOT EXISTS auth_sessions_expires_at_idx ON auth_sessions(expires_at);

CREATE TABLE IF NOT EXISTS quiz_attempts (
  id UUID PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  client_attempt_id TEXT NOT NULL,
  question_id TEXT NOT NULL REFERENCES questions(question_id),
  concept_id TEXT NOT NULL REFERENCES concepts(concept_id),
  selected_answer TEXT NOT NULL,
  correct BOOLEAN NOT NULL,
  misconception_tag TEXT,
  attempted_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (student_id, client_attempt_id),
  CHECK (concept_id LIKE '%|%|%|%')
);

CREATE INDEX IF NOT EXISTS quiz_attempts_student_attempted_at_idx
  ON quiz_attempts(student_id, attempted_at DESC);
CREATE INDEX IF NOT EXISTS quiz_attempts_student_concept_idx
  ON quiz_attempts(student_id, concept_id);

ALTER TABLE quiz_attempts
  ADD COLUMN IF NOT EXISTS client_attempt_id TEXT;

UPDATE quiz_attempts
SET client_attempt_id = 'legacy-' || id::text
WHERE client_attempt_id IS NULL;

ALTER TABLE quiz_attempts
  ALTER COLUMN client_attempt_id SET NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS quiz_attempts_student_client_attempt_uidx
  ON quiz_attempts(student_id, client_attempt_id);

CREATE TABLE IF NOT EXISTS learning_mastery (
  student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  concept_id TEXT NOT NULL REFERENCES concepts(concept_id),
  mastery NUMERIC NOT NULL CHECK (mastery >= 0 AND mastery <= 1),
  attempts INTEGER NOT NULL CHECK (attempts >= 0),
  correct_attempts INTEGER NOT NULL CHECK (correct_attempts >= 0 AND correct_attempts <= attempts),
  last_attempt_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (student_id, concept_id),
  CHECK (concept_id LIKE '%|%|%|%')
);

CREATE INDEX IF NOT EXISTS learning_mastery_student_id_idx ON learning_mastery(student_id);

CREATE TABLE IF NOT EXISTS misconception_evidence (
  id UUID PRIMARY KEY,
  student_id UUID NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  concept_id TEXT NOT NULL REFERENCES concepts(concept_id),
  question_id TEXT REFERENCES questions(question_id),
  misconception_tag TEXT NOT NULL,
  selected_answer TEXT,
  evidence_count INTEGER NOT NULL CHECK (evidence_count >= 0),
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (concept_id LIKE '%|%|%|%')
);

CREATE INDEX IF NOT EXISTS misconception_evidence_student_concept_idx
  ON misconception_evidence(student_id, concept_id);
CREATE INDEX IF NOT EXISTS misconception_evidence_student_tag_idx
  ON misconception_evidence(student_id, misconception_tag);
