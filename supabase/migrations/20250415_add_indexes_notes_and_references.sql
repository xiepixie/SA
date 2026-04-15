-- ============================================
-- Add Performance Indexes for Notes, Note References, and Questions
-- Purpose: Optimize WHERE, JOIN, and ORDER BY clauses in new API routes
-- Tables: notes, note_references, error_questions
-- ============================================

-- ============================================
-- 1. notes table indexes
-- ============================================

-- [Perf] Composite index for list/search/folders queries filtering by user + type
-- Used by: GET /notes (list), GET /notes/search, GET /notes/folders
CREATE INDEX IF NOT EXISTS idx_notes_user_type
  ON public.notes (user_id, type);

-- [Perf] Composite index for folders endpoint: WHERE user_id = ? AND type = 'GLOBAL' AND is_folder = true
-- Used by: GET /notes/folders
CREATE INDEX IF NOT EXISTS idx_notes_user_type_folder
  ON public.notes (user_id, type, is_folder)
  WHERE is_folder = true;

-- [Perf] Index on question_id for Question Jot lookup
-- Used by: GET /notes?questionId=xxx (filter by linked question)
CREATE INDEX IF NOT EXISTS idx_notes_question_id
  ON public.notes (question_id)
  WHERE question_id IS NOT NULL;

-- [Perf] Index on parent_id for folder tree navigation
-- Used by: GET /notes?parentId=xxx (child listing)
CREATE INDEX IF NOT EXISTS idx_notes_parent_id
  ON public.notes (parent_id);

-- [Perf] Composite index for cursor-based pagination with updated_at ordering
-- Used by: GET /notes (list with ORDER BY updated_at DESC), GET /notes/search
CREATE INDEX IF NOT EXISTS idx_notes_user_updated
  ON public.notes (user_id, updated_at DESC);

-- [Perf] GIN trigram index on plain_text for ILIKE full-text search
-- Used by: GET /notes (search with q parameter using ILIKE on plain_text)
-- Requires: pg_trgm extension (already enabled in schema)
CREATE INDEX IF NOT EXISTS trgm_idx_notes_plain_text
  ON public.notes USING GIN (plain_text gin_trgm_ops);

-- [Perf] GIN trigram index on title for ILIKE search
-- Used by: GET /notes/search (ILIKE on title)
CREATE INDEX IF NOT EXISTS trgm_idx_notes_title
  ON public.notes USING GIN (title gin_trgm_ops);

-- ============================================
-- 2. note_references table indexes
-- ============================================

-- [Perf] Index on source_note_id for JOIN from note_references to notes
-- Used by: GET /notes/references (JOIN notes:source_note_id)
CREATE INDEX IF NOT EXISTS idx_note_refs_source
  ON public.note_references (source_note_id);

-- [Perf] Index on target_question_id for backlink lookup
-- Used by: GET /notes/references?targetQuestionId=xxx
CREATE INDEX IF NOT EXISTS idx_note_refs_target_question
  ON public.note_references (target_question_id)
  WHERE target_question_id IS NOT NULL;

-- [Perf] Index on target_note_id for backlink lookup
-- Used by: GET /notes/references?targetNoteId=xxx
CREATE INDEX IF NOT EXISTS idx_note_refs_target_note
  ON public.note_references (target_note_id)
  WHERE target_note_id IS NOT NULL;

-- ============================================
-- 3. error_questions table indexes (new query patterns)
-- ============================================

-- [Perf] Index on subject_id for multi-subject IN() filtering
-- Used by: GET /questions?subjectIds=a,b,c (new multi-subject filter)
-- Note: FK exists but PostgreSQL does not auto-create indexes on FK columns
CREATE INDEX IF NOT EXISTS idx_questions_subject_id
  ON public.error_questions (subject_id)
  WHERE subject_id IS NOT NULL;
