import { randomUUID } from 'node:crypto';
import { Pool } from 'pg';
import type {
  QuizAttempt,
  QuizAttemptInput,
  QuizAttemptRepository,
  QuizAttemptWriteResult,
} from '../domain/learning.js';

type QuizAttemptRow = {
  id: string;
  client_attempt_id: string;
  question_id: string;
  concept_id: string;
  selected_answer: string;
  correct: boolean;
  misconception_tag: string | null;
  attempted_at: Date;
  created_at: Date;
  created: boolean;
};

const toQuizAttempt = (row: QuizAttemptRow): QuizAttempt => ({
  id: row.id,
  clientAttemptId: row.client_attempt_id,
  questionId: row.question_id,
  conceptId: row.concept_id,
  selectedAnswer: row.selected_answer,
  correct: row.correct,
  ...(row.misconception_tag ? { misconceptionTag: row.misconception_tag } : {}),
  attemptedAt: row.attempted_at.toISOString(),
  createdAt: row.created_at.toISOString(),
});

export class PostgresQuizAttemptRepository implements QuizAttemptRepository {
  constructor(private readonly pool: Pool) {}

  async createOrGetQuizAttempt(studentId: string, input: QuizAttemptInput): Promise<QuizAttemptWriteResult> {
    const result = await this.pool.query<QuizAttemptRow>(
      `WITH inserted AS (
         INSERT INTO quiz_attempts
           (id, student_id, client_attempt_id, question_id, concept_id, selected_answer, correct, misconception_tag, attempted_at)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, COALESCE($9, NOW()))
         ON CONFLICT (student_id, client_attempt_id) DO NOTHING
         RETURNING id, client_attempt_id, question_id, concept_id, selected_answer, correct, misconception_tag, attempted_at, created_at
       )
       SELECT id, client_attempt_id, question_id, concept_id, selected_answer, correct, misconception_tag, attempted_at, created_at, TRUE AS created
       FROM inserted
       UNION ALL
       SELECT id, client_attempt_id, question_id, concept_id, selected_answer, correct, misconception_tag, attempted_at, created_at, FALSE AS created
       FROM quiz_attempts
       WHERE student_id = $2 AND client_attempt_id = $3 AND NOT EXISTS (SELECT 1 FROM inserted)
       LIMIT 1`,
      [
        randomUUID(),
        studentId,
        input.clientAttemptId,
        input.questionId,
        input.conceptId,
        input.selectedAnswer,
        input.correct,
        input.misconceptionTag ?? null,
        input.attemptedAt ?? null,
      ],
    );
    return { attempt: toQuizAttempt(result.rows[0]), created: result.rows[0].created };
  }

  async getQuizAttemptsForStudent(studentId: string): Promise<QuizAttempt[]> {
    const result = await this.pool.query<QuizAttemptRow>(
      `SELECT id, client_attempt_id, question_id, concept_id, selected_answer, correct, misconception_tag, attempted_at, created_at, TRUE AS created
       FROM quiz_attempts
       WHERE student_id = $1
       ORDER BY attempted_at DESC, created_at DESC`,
      [studentId],
    );
    return result.rows.map(toQuizAttempt);
  }
}