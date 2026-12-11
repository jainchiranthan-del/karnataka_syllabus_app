import request from 'supertest';
import { describe, expect, it } from 'vitest';
import type { AuthRepository, SignupInput, StudentProfile } from '../src/domain/auth.js';
import { createApp } from '../src/app.js';
import { AuthService } from '../src/services/auth_service.js';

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

const createMemoryAuthRepository = () => new MemoryAuthRepository();

const config = {
  nodeEnv: 'test',
  port: 0,
  aiProvider: 'disabled',
  aiBaseUrl: 'https://example.test',
  aiModel: 'test-model',
  corsOrigins: ['http://localhost:3000'],
};

const createAuthApp = (repository = createMemoryAuthRepository()) => createApp({
  config,
  authService: new AuthService(repository),
});

describe('authentication foundation', () => {
  it('successful signup creates a student session', async () => {
    const app = createAuthApp();
    const signup = await request(app).post('/api/v1/auth/signup').send({
      name: 'Ananya Rao',
      email: 'ANANYA@example.com',
      password: 'correct horse battery',
      grade: 'Class 9',
    });

    expect(signup.status).toBe(201);
    expect(signup.body.data.token).toEqual(expect.any(String));
    expect(signup.body.data.student).toMatchObject({
      name: 'Ananya Rao',
      email: 'ananya@example.com',
      grade: 'Class 9',
    });
    expect(JSON.stringify(signup.body)).not.toContain('password_hash');
    expect(JSON.stringify(signup.body)).not.toContain('correct horse');
  });

  it('rejects duplicate email addresses', async () => {
    const app = createAuthApp();
    await request(app).post('/api/v1/auth/signup').send({
      name: 'Student One',
      email: 'student@example.com',
      password: 'correct horse battery',
      grade: '6th Grade',
    });

    const duplicate = await request(app).post('/api/v1/auth/signup').send({
      name: 'Student Two',
      email: 'student@example.com',
      password: 'another secure password',
      grade: 'Class 7',
    });

    expect(duplicate.status).toBe(409);
    expect(duplicate.body.error).toBe('An account with that email already exists.');
  });

  it.each([
    ['Class 9', '9'],
    ['Class 10', '10'],
    ['9', '9'],
  ])('stores %s as canonical grade %s', async (grade, canonicalGrade) => {
    const repository = createMemoryAuthRepository();
    const app = createAuthApp(repository);

    const signup = await request(app).post('/api/v1/auth/signup').send({
      name: 'Grade Check',
      email: `grade-${canonicalGrade}@example.com`,
      password: 'correct horse battery',
      grade,
    });

    expect(signup.status).toBe(201);
    const record = await repository.findStudentByEmail(`grade-${canonicalGrade}@example.com`);
    expect(record?.student.grade).toBe(canonicalGrade);
    expect(signup.body.data.student.grade).toBe(`Class ${canonicalGrade}`);
  });

  it('rejects invalid signup payloads', async () => {
    const app = createAuthApp();
    const response = await request(app).post('/api/v1/auth/signup').send({
      name: '',
      email: 'bad-email',
      password: 'short',
      grade: 'Class 5',
    });

    expect(response.status).toBe(400);
    expect(response.body.error).toBeTruthy();
  });

  it('successful login returns a valid session', async () => {
    const app = createAuthApp();
    await request(app).post('/api/v1/auth/signup').send({
      name: 'Student',
      email: 'login@example.com',
      password: 'correct horse battery',
      grade: 'Class 8',
    });

    const login = await request(app).post('/api/v1/auth/login').send({
      email: 'login@example.com',
      password: 'correct horse battery',
    });

    expect(login.status).toBe(200);
    expect(login.body.data.token).toEqual(expect.any(String));
    expect(login.body.data.student.email).toBe('login@example.com');
    expect(JSON.stringify(login.body)).not.toContain('password_hash');
  });

  it('rejects incorrect password', async () => {
    const app = createAuthApp();
    await request(app).post('/api/v1/auth/signup').send({
      name: 'Student',
      email: 'wrong-pass@example.com',
      password: 'correct horse battery',
      grade: '6th Grade',
    });

    const response = await request(app).post('/api/v1/auth/login').send({
      email: 'wrong-pass@example.com',
      password: 'wrong password',
    });

    expect(response.status).toBe(401);
    expect(response.body.error).toBe('Invalid email or password.');
    expect(JSON.stringify(response.body)).not.toContain('correct horse');
  });

  it('returns the student profile for a valid session', async () => {
    const app = createAuthApp();
    const signup = await request(app).post('/api/v1/auth/signup').send({
      name: 'Profile User',
      email: 'profile@example.com',
      password: 'correct horse battery',
      grade: 'Class 10',
    });

    const me = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${signup.body.data.token}`);

    expect(me.status).toBe(200);
    expect(me.body.data).toMatchObject({
      id: expect.any(String),
      name: 'Profile User',
      email: 'profile@example.com',
      grade: 'Class 10',
    });
  });

  it('rejects /me without a valid session', async () => {
    const app = createAuthApp();

    const missing = await request(app).get('/api/v1/auth/me');
    const invalid = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', 'Bearer invalid-token');

    expect(missing.status).toBe(401);
    expect(invalid.status).toBe(401);
  });

  it('logs out and invalidates the session', async () => {
    const app = createAuthApp();
    const signup = await request(app).post('/api/v1/auth/signup').send({
      name: 'Student',
      email: 'logout@example.com',
      password: 'correct horse battery',
      grade: '10',
    });
    const token = signup.body.data.token;

    const logout = await request(app)
      .post('/api/v1/auth/logout')
      .set('Authorization', `Bearer ${token}`);
    const me = await request(app)
      .get('/api/v1/auth/me')
      .set('Authorization', `Bearer ${token}`);

    expect(logout.status).toBe(204);
    expect(me.status).toBe(401);
  });

  it('never returns password hashes in login or signup responses', async () => {
    const app = createAuthApp();
    const signup = await request(app).post('/api/v1/auth/signup').send({
      name: 'Hash Check',
      email: 'hashcheck@example.com',
      password: 'correct horse battery',
      grade: 'Class 7',
    });
    const login = await request(app).post('/api/v1/auth/login').send({
      email: 'hashcheck@example.com',
      password: 'correct horse battery',
    });

    expect(JSON.stringify(signup.body)).not.toContain('password_hash');
    expect(JSON.stringify(signup.body)).not.toContain('passwordHash');
    expect(JSON.stringify(login.body)).not.toContain('password_hash');
    expect(JSON.stringify(login.body)).not.toContain('passwordHash');
  });
});
