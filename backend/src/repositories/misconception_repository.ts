import { randomUUID } from 'node:crypto';
import { Pool } from 'pg';
import type {
  MisconceptionEvidence,
  MisconceptionEvidenceInput,
  MisconceptionRepository,
} from '../domain/learning.js';

type MisconceptionRow = {
  id: string;
  concept_id: string;
  question_id: string | null;
  misconception_tag: string;
  selected_answer: string | null;
  evidence_count: number;
  last_seen_at: Date;
  created_at: Date;
  updated_at: Date;
};

const toEvidence = (row: MisconceptionRow): MisconceptionEvidence => ({
  id: row.id,
  conceptId: row.concept_id,
  ...(row.question_id ? { questionId: row.question_id } : {}),
  misconceptionTag: row.misconception_tag,
  ...(row.selected_answer ? { selectedAnswer: row.selected_answer } : {}),
  evidenceCount: row.evidence_count,
  lastSeenAt: row.last_seen_at.toISOString(),
  createdAt: row.created_at.toISOString(),
  updatedAt: row.updated_at.toISOString(),
});

const evidenceColumns = `id, concept_id, question_id, misconception_tag, selected_answer,
  evidence_count, last_seen_at, created_at, updated_at`;

export class PostgresMisconceptionRepository implements MisconceptionRepository {
  constructor(private readonly pool: Pool) {}

  async getMisconceptionsForStudent(studentId: string): Promise<MisconceptionEvidence[]> {
    const result = await this.pool.query<MisconceptionRow>(
      `SELECT ${evidenceColumns}
       FROM misconception_evidence
       WHERE student_id = $1
       ORDER BY last_seen_at DESC, updated_at DESC`,
      [studentId],
    );
    return result.rows.map(toEvidence);
  }

  async upsertMisconceptionEvidence(
    studentId: string,
    input: MisconceptionEvidenceInput,
  ): Promise<MisconceptionEvidence> {
    const existing = await this.pool.query<MisconceptionRow>(
      `SELECT ${evidenceColumns}
       FROM misconception_evidence
       WHERE student_id = $1
         AND concept_id = $2
         AND misconception_tag = $3
         AND question_id IS NOT DISTINCT FROM $4
       LIMIT 1`,
      [studentId, input.conceptId, input.misconceptionTag, input.questionId ?? null],
    );

    if (existing.rows[0]) {
      const result = await this.pool.query<MisconceptionRow>(
        `UPDATE misconception_evidence
         SET selected_answer = $2, evidence_count = $3, last_seen_at = COALESCE($4, NOW()), updated_at = NOW()
         WHERE student_id = $1 AND id = $5
         RETURNING ${evidenceColumns}`,
        [
          studentId,
          input.selectedAnswer ?? null,
          input.evidenceCount,
          input.lastSeenAt ?? null,
          existing.rows[0].id,
        ],
      );
      return toEvidence(result.rows[0]);
    }

    const result = await this.pool.query<MisconceptionRow>(
      `INSERT INTO misconception_evidence
         (id, student_id, concept_id, question_id, misconception_tag, selected_answer, evidence_count, last_seen_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, COALESCE($8, NOW()))
       RETURNING ${evidenceColumns}`,
      [
        randomUUID(),
        studentId,
        input.conceptId,
        input.questionId ?? null,
        input.misconceptionTag,
        input.selectedAnswer ?? null,
        input.evidenceCount,
        input.lastSeenAt ?? null,
      ],
    );
    return toEvidence(result.rows[0]);
  }
}