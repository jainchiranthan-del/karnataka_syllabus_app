import request from 'supertest';
import { describe, expect, it } from 'vitest';
import type { AuthRepository, SignupInput, StudentProfile } from '../src/domain/auth.js';
import type {
  LearningMastery,
  LearningMasteryInput,
  LearningMasteryRepository,
  MisconceptionEvidence,
  MisconceptionEvidenceInput,
  MisconceptionRepository,
  QuizAttempt,
  QuizAttemptInput,
  QuizAttemptRepository,
  QuizAttemptWriteResult,
} from '../src/domain/learning.js';
import { createApp } from '../src/app.js';
import { AuthService } from '../src/services/auth_service.js';

const config = {
  nodeEnv: 'test',
  port: 0,
  aiProvider: 'disabled',
  aiBaseUrl: 'https://example.test',
  aiModel: 'test-model',
  corsOrigins: ['http://localhost:3000'],
};

const conceptId = '9|Science|Electricity|SIUnitsOfCurrent';
const secondConceptId = '9|Science|TransportationInPlants|Transpiration';

class MemoryAuthRepository implements AuthRepository {
  private readonly records = new Map<string, { student: StudentProfile; passwordHash: string }>();
  private readonly sessions = new Map<string, { studentId: string; expiresAt: Date }>();

  async createStudent(input: SignupInput, passwordHash: string): Promise<StudentProfile> {
    const student = {
      id: `student-${this.records.size + 1}`,
      name: input.name,
      email: input.email,
      grade: input.grade,
      createdAt: new Date().toISOString(),
    };
    this.records.set(student.email, { student, passwordHash });
    return student;
  }

  async findStudentByEmail(email: string) {
    return this.records.get(email);
  }

  async createSession(studentId: string, tokenHash: string, expiresAt: Date): Promise<void> {
    this.sessions.set(tokenHash, { studentId, expiresAt });
  }

  async findSession(tokenHash: string) {
    const session = this.sessions.get(tokenHash);
    if (!session) return undefined;
    const record = [...this.records.values()].find(({ student }) => student.id === session.studentId);
    return record ? { student: record.student, expiresAt: session.expiresAt } : undefined;
  }

  async revokeSession(tokenHash: string): Promise<void> {
    this.sessions.delete(tokenHash);
  }
}

class MemoryLearningRepositories implements QuizAttemptRepository, LearningMasteryRepository, MisconceptionRepository {
  private readonly attempts = new Map<string, QuizAttempt[]>();
  private readonly mastery = new Map<string, LearningMastery[]>();
  private readonly evidence = new Map<string, MisconceptionEvidence[]>();
  private nextId = 1;

  async createOrGetQuizAttempt(studentId: string, input: QuizAttemptInput): Promise<QuizAttemptWriteResult> {
    const existing = (this.attempts.get(studentId) ?? []).find(
      (attempt) => attempt.clientAttemptId === input.clientAttemptId,
    );
    if (existing) return { attempt: existing, created: false };
    const attempt: QuizAttempt = {
      id: `attempt-${this.nextId++}`,
      clientAttemptId: input.clientAttemptId,
      questionId: input.questionId,
      conceptId: input.conceptId,
      selectedAnswer: input.selectedAnswer,
      correct: input.correct,
      ...(input.misconceptionTag ? { misconceptionTag: input.misconceptionTag } : {}),
      attemptedAt: (input.attemptedAt ?? new Date()).toISOString(),
      createdAt: new Date().toISOString(),
    };
    this.attempts.set(studentId, [...(this.attempts.get(studentId) ?? []), attempt]);
    return { attempt, created: true };
  }

  async getQuizAttemptsForStudent(studentId: string): Promise<QuizAttempt[]> {
    return this.attempts.get(studentId) ?? [];
  }

  async getMasteryForStudent(studentId: string): Promise<LearningMastery[]> {
    return this.mastery.get(studentId) ?? [];
  }

  async upsertMastery(studentId: string, input: LearningMasteryInput): Promise<LearningMastery> {
    const item: LearningMastery = {
      conceptId: input.conceptId,
      mastery: input.mastery,
      attempts: input.attempts,
      correctAttempts: input.correctAttempts,
      ...(input.lastAttemptAt ? { lastAttemptAt: input.lastAttemptAt.toISOString() } : {}),
      updatedAt: new Date().toISOString(),
    };
    const current = (this.mastery.get(studentId) ?? []).filter((value) => value.conceptId !== input.conceptId);
    this.mastery.set(studentId, [...current, item]);
    return item;
  }

  async getMisconceptionsForStudent(studentId: string): Promise<MisconceptionEvidence[]> {
    return this.evidence.get(studentId) ?? [];
  }

  async upsertMisconceptionEvidence(studentId: string, input: MisconceptionEvidenceInput): Promise<MisconceptionEvidence> {
    const item: MisconceptionEvidence = {
      id: `evidence-${this.nextId++}`,
      conceptId: input.conceptId,
      ...(input.questionId ? { questionId: input.questionId } : {}),
      misconceptionTag: input.misconceptionTag,
      ...(input.selectedAnswer ? { selectedAnswer: input.selectedAnswer } : {}),
      evidenceCount: input.evidenceCount,
      lastSeenAt: (input.lastSeenAt ?? new Date()).toISOString(),
      createdAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    };
    const current = (this.evidence.get(studentId) ?? []).filter(
      (value) => value.conceptId !== input.conceptId || value.misconceptionTag !== input.misconceptionTag,
    );
    this.evidence.set(studentId, [...current, item]);
    return item;
  }
}

const createFixture = () => {
  const authService = new AuthService(new MemoryAuthRepository());
  const repositories = new MemoryLearningRepositories();
  const app = createApp({
    config,
    authService,
    quizAttemptRepository: repositories,
    learningMasteryRepository: repositories,
    misconceptionRepository: repositories,
  });
  return { app };
};

const signup = async (app: ReturnType<typeof createApp>, email: string) => {
  const response = await request(app).post('/api/v1/auth/signup').send({
    name: 'Test Student',
    email,
    password: 'correct horse battery',
    grade: 'Class 9',
  });
  expect(response.status).toBe(201);
  return response.body.data.token as string;
};

describe('authenticated learning persistence', () => {
  it('authenticated student can create and retrieve only their own attempts', async () => {
    const { app } = createFixture();
    const firstToken = await signup(app, 'first@example.com');
    const secondToken = await signup(app, 'second@example.com');

    const created = await request(app)
      .post('/api/v1/learning/attempts')
      .set('Authorization', `Bearer ${firstToken}`)
      .send({
        studentId: 'student-2',
        clientAttemptId: 'client-attempt-1',
        questionId: '9-science-q1',
        conceptId,
        selectedAnswer: 'Ampere',
        correct: true,
      });

    expect(created.status).toBe(201);
    expect(created.body.data).toMatchObject({ clientAttemptId: 'client-attempt-1' });
    expect(created.body.data).not.toHaveProperty('studentId');
    expect((await request(app).get('/api/v1/learning/attempts').set('Authorization', `Bearer ${firstToken}`)).body.data).toHaveLength(1);
    expect((await request(app).get('/api/v1/learning/attempts').set('Authorization', `Bearer ${secondToken}`)).body.data).toHaveLength(0);
  });

  it('is idempotent for the same student and client attempt ID', async () => {
    const { app } = createFixture();
    const token = await signup(app, 'idempotent@example.com');
    const payload = {
      clientAttemptId: 'client-attempt-repeat',
      questionId: '9-science-q1',
      conceptId,
      selectedAnswer: 'Ampere',
      correct: true,
    };

    const first = await request(app).post('/api/v1/learning/attempts').set('Authorization', `Bearer ${token}`).send(payload);
    const second = await request(app).post('/api/v1/learning/attempts').set('Authorization', `Bearer ${token}`).send(payload);
    const different = await request(app).post('/api/v1/learning/attempts').set('Authorization', `Bearer ${token}`).send({ ...payload, clientAttemptId: 'client-attempt-new' });
    const list = await request(app).get('/api/v1/learning/attempts').set('Authorization', `Bearer ${token}`);

    expect(first.status).toBe(201);
    expect(second.status).toBe(200);
    expect(second.body.data.id).toBe(first.body.data.id);
    expect(different.status).toBe(201);
    expect(list.body.data).toHaveLength(2);
  });

  it('allows the same client attempt ID for a different student', async () => {
    const { app } = createFixture();
    const firstToken = await signup(app, 'idempotent-first@example.com');
    const secondToken = await signup(app, 'idempotent-second@example.com');
    const payload = {
      clientAttemptId: 'same-on-two-devices',
      questionId: '9-science-q1',
      conceptId,
      selectedAnswer: 'Ampere',
      correct: true,
    };

    const first = await request(app).post('/api/v1/learning/attempts').set('Authorization', `Bearer ${firstToken}`).send(payload);
    const second = await request(app).post('/api/v1/learning/attempts').set('Authorization', `Bearer ${secondToken}`).send(payload);
    const firstList = await request(app).get('/api/v1/learning/attempts').set('Authorization', `Bearer ${firstToken}`);
    const secondList = await request(app).get('/api/v1/learning/attempts').set('Authorization', `Bearer ${secondToken}`);

    expect(first.status).toBe(201);
    expect(second.status).toBe(201);
    expect(second.body.data.id).not.toBe(first.body.data.id);
    expect(firstList.body.data).toHaveLength(1);
    expect(secondList.body.data).toHaveLength(1);
  });

  it('authenticated student can retrieve and upsert mastery', async () => {
    const { app } = createFixture();
    const token = await signup(app, 'mastery@example.com');
    const response = await request(app)
      .put(`/api/v1/learning/mastery/${encodeURIComponent(conceptId)}`)
      .set('Authorization', `Bearer ${token}`)
      .send({ mastery: 0.75, attempts: 4, correctAttempts: 3 });

    expect(response.status).toBe(200);
    expect(response.body.data).toMatchObject({ conceptId, mastery: 0.75, attempts: 4, correctAttempts: 3 });
    const list = await request(app).get('/api/v1/learning/mastery').set('Authorization', `Bearer ${token}`);
    expect(list.status).toBe(200);
    expect(list.body.data).toHaveLength(1);
  });

  it('rejects invalid mastery values', async () => {
    const { app } = createFixture();
    const token = await signup(app, 'invalid-mastery@example.com');
    const response = await request(app)
      .put(`/api/v1/learning/mastery/${encodeURIComponent(conceptId)}`)
      .set('Authorization', `Bearer ${token}`)
      .send({ mastery: 1.5, attempts: 1, correctAttempts: 2 });

    expect(response.status).toBe(400);
  });

  it('creates and retrieves misconception evidence', async () => {
    const { app } = createFixture();
    const token = await signup(app, 'misconception@example.com');
    const created = await request(app)
      .post('/api/v1/learning/misconceptions')
      .set('Authorization', `Bearer ${token}`)
      .send({ conceptId: secondConceptId, questionId: '9-science-q2', misconceptionTag: 'water-loss', evidenceCount: 2 });

    expect(created.status).toBe(200);
    const list = await request(app).get('/api/v1/learning/misconceptions').set('Authorization', `Bearer ${token}`);
    expect(list.status).toBe(200);
    expect(list.body.data).toMatchObject([{ conceptId: secondConceptId, misconceptionTag: 'water-loss', evidenceCount: 2 }]);
  });

  it('requires a valid non-revoked bearer session', async () => {
    const { app } = createFixture();
    expect((await request(app).get('/api/v1/learning/attempts')).status).toBe(401);
    expect((await request(app).get('/api/v1/learning/attempts').set('Authorization', 'Bearer invalid-token')).status).toBe(401);

    const token = await signup(app, 'revoked@example.com');
    expect((await request(app).post('/api/v1/auth/logout').set('Authorization', `Bearer ${token}`)).status).toBe(204);
    expect((await request(app).get('/api/v1/learning/attempts').set('Authorization', `Bearer ${token}`)).status).toBe(401);
  });

  it('never exposes passwords, token hashes, or session secrets', async () => {
    const { app } = createFixture();
    const token = await signup(app, 'secrets@example.com');
    const response = await request(app)
      .post('/api/v1/learning/attempts')
      .set('Authorization', `Bearer ${token}`)
      .send({ clientAttemptId: 'secret-safe-attempt', questionId: '9-science-q1', conceptId, selectedAnswer: 'Ampere', correct: true });

    const serialized = JSON.stringify(response.body);
    expect(serialized).not.toContain('password_hash');
    expect(serialized).not.toContain('token_hash');
    expect(serialized).not.toContain('correct horse battery');
  });

  it('rejects missing and empty client attempt IDs', async () => {
    const { app } = createFixture();
    const token = await signup(app, 'attempt-id-validation@example.com');
    const base = { questionId: '9-science-q1', conceptId, selectedAnswer: 'Ampere', correct: true };

    const missing = await request(app).post('/api/v1/learning/attempts').set('Authorization', `Bearer ${token}`).send(base);
    const empty = await request(app).post('/api/v1/learning/attempts').set('Authorization', `Bearer ${token}`).send({ ...base, clientAttemptId: '   ' });

    expect(missing.status).toBe(400);
    expect(empty.status).toBe(400);
  });
});
