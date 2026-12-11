import { Pool } from 'pg';
import type { LearningMastery, LearningMasteryInput, LearningMasteryRepository } from '../domain/learning.js';

type LearningMasteryRow = {
  concept_id: string;
  mastery: number;
  attempts: number;
  correct_attempts: number;
  last_attempt_at: Date | null;
  updated_at: Date;
};

const toMastery = (row: LearningMasteryRow): LearningMastery => ({
  conceptId: row.concept_id,
  mastery: Number(row.mastery),
  attempts: row.attempts,
  correctAttempts: row.correct_attempts,
  ...(row.last_attempt_at ? { lastAttemptAt: row.last_attempt_at.toISOString() } : {}),
  updatedAt: row.updated_at.toISOString(),
});

export class PostgresLearningMasteryRepository implements LearningMasteryRepository {
  constructor(private readonly pool: Pool) {}

  async getMasteryForStudent(studentId: string): Promise<LearningMastery[]> {
    const result = await this.pool.query<LearningMasteryRow>(
      `SELECT concept_id, mastery, attempts, correct_attempts, last_attempt_at, updated_at
       FROM learning_mastery
       WHERE student_id = $1
       ORDER BY concept_id`,
      [studentId],
    );
    return result.rows.map(toMastery);
  }

  async upsertMastery(studentId: string, input: LearningMasteryInput): Promise<LearningMastery> {
    const result = await this.pool.query<LearningMasteryRow>(
      `INSERT INTO learning_mastery
         (student_id, concept_id, mastery, attempts, correct_attempts, last_attempt_at)
       VALUES ($1, $2, $3, $4, $5, $6)
       ON CONFLICT (student_id, concept_id) DO UPDATE SET
         mastery = EXCLUDED.mastery,
         attempts = EXCLUDED.attempts,
         correct_attempts = EXCLUDED.correct_attempts,
         last_attempt_at = EXCLUDED.last_attempt_at,
         updated_at = NOW()
       RETURNING concept_id, mastery, attempts, correct_attempts, last_attempt_at, updated_at`,
      [studentId, input.conceptId, input.mastery, input.attempts, input.correctAttempts, input.lastAttemptAt ?? null],
    );
    return toMastery(result.rows[0]);
  }
}