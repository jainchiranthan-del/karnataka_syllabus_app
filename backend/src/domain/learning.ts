export type QuizAttempt = {
  id: string;
  clientAttemptId: string;
  questionId: string;
  conceptId: string;
  selectedAnswer: string;
  correct: boolean;
  misconceptionTag?: string;
  attemptedAt: string;
  createdAt: string;
};

export type QuizAttemptInput = {
  clientAttemptId: string;
  questionId: string;
  conceptId: string;
  selectedAnswer: string;
  correct: boolean;
  misconceptionTag?: string | null;
  attemptedAt?: Date;
};

export type QuizAttemptWriteResult = {
  attempt: QuizAttempt;
  created: boolean;
};

export type LearningMastery = {
  conceptId: string;
  mastery: number;
  attempts: number;
  correctAttempts: number;
  lastAttemptAt?: string;
  updatedAt: string;
};

export type LearningMasteryInput = {
  conceptId: string;
  mastery: number;
  attempts: number;
  correctAttempts: number;
  lastAttemptAt?: Date | null;
};

export type MisconceptionEvidence = {
  id: string;
  conceptId: string;
  questionId?: string;
  misconceptionTag: string;
  selectedAnswer?: string;
  evidenceCount: number;
  lastSeenAt: string;
  createdAt: string;
  updatedAt: string;
};

export type MisconceptionEvidenceInput = {
  conceptId: string;
  questionId?: string | null;
  misconceptionTag: string;
  selectedAnswer?: string | null;
  evidenceCount: number;
  lastSeenAt?: Date;
};

export interface QuizAttemptRepository {
  createOrGetQuizAttempt(studentId: string, input: QuizAttemptInput): Promise<QuizAttemptWriteResult>;
  getQuizAttemptsForStudent(studentId: string): Promise<QuizAttempt[]>;
}

export interface LearningMasteryRepository {
  getMasteryForStudent(studentId: string): Promise<LearningMastery[]>;
  upsertMastery(studentId: string, input: LearningMasteryInput): Promise<LearningMastery>;
}

export interface MisconceptionRepository {
  getMisconceptionsForStudent(studentId: string): Promise<MisconceptionEvidence[]>;
  upsertMisconceptionEvidence(
    studentId: string,
    input: MisconceptionEvidenceInput,
  ): Promise<MisconceptionEvidence>;
}