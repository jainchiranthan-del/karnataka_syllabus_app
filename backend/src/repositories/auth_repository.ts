import { randomUUID } from 'node:crypto';
import { Pool } from 'pg';
import type { AuthRepository, SignupInput, StudentProfile } from '../domain/auth.js';

export class PostgresAuthRepository implements AuthRepository {
  constructor(private readonly pool: Pool) {}

  async createStudent(input: SignupInput, passwordHash: string): Promise<StudentProfile> {
    const id = randomUUID();
    const result = await this.pool.query<{
      id: string;
      name: string;
      email: string;
      grade: string;
      created_at: Date;
    }>(
      `INSERT INTO students (id, name, email, grade, password_hash)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, name, email, grade, created_at`,
      [id, input.name, input.email, input.grade, passwordHash],
    );
    return toStudent(result.rows[0]);
  }

  async findStudentByEmail(email: string) {
    const result = await this.pool.query<{
      id: string;
      name: string;
      email: string;
      grade: string;
      created_at: Date;
      password_hash: string;
    }>(
      `SELECT id, name, email, grade, created_at, password_hash
       FROM students WHERE email = $1`,
      [email],
    );
    const row = result.rows[0];
    return row ? { student: toStudent(row), passwordHash: row.password_hash } : undefined;
  }

  async createSession(studentId: string, tokenHash: string, expiresAt: Date): Promise<void> {
    await this.pool.query(
      `INSERT INTO auth_sessions (token_hash, student_id, expires_at)
       VALUES ($1, $2, $3)`,
      [tokenHash, studentId, expiresAt],
    );
  }

  async findSession(tokenHash: string) {
    const result = await this.pool.query<{
      id: string;
      name: string;
      email: string;
      grade: string;
      created_at: Date;
      expires_at: Date;
    }>(
      `SELECT s.id, s.name, s.email, s.grade, s.created_at, a.expires_at
       FROM auth_sessions a JOIN students s ON s.id = a.student_id
       WHERE a.token_hash = $1 AND a.revoked_at IS NULL`,
      [tokenHash],
    );
    const row = result.rows[0];
    return row ? { student: toStudent(row), expiresAt: row.expires_at } : undefined;
  }

  async revokeSession(tokenHash: string): Promise<void> {
    await this.pool.query(
      `UPDATE auth_sessions SET revoked_at = NOW()
       WHERE token_hash = $1 AND revoked_at IS NULL`,
      [tokenHash],
    );
  }
}

export class InMemoryAuthRepository implements AuthRepository {
  private readonly students = new Map<string, { student: StudentProfile; passwordHash: string }>();
  private readonly sessions = new Map<string, { studentId: string; expiresAt: Date }>();

  async createStudent(input: SignupInput, passwordHash: string): Promise<StudentProfile> {
    const student: StudentProfile = {
      id: randomUUID(),
      name: input.name,
      email: input.email,
      grade: input.grade,
      createdAt: new Date().toISOString(),
    };
    this.students.set(student.email, { student, passwordHash });
    return student;
  }

  async findStudentByEmail(email: string) {
    return this.students.get(email);
  }

  async createSession(studentId: string, tokenHash: string, expiresAt: Date): Promise<void> {
    this.sessions.set(tokenHash, { studentId, expiresAt });
  }

  async findSession(tokenHash: string) {
    const session = this.sessions.get(tokenHash);
    if (!session) return undefined;
    const record = [...this.students.values()]
      .find(({ student }) => student.id === session.studentId);
    return record
      ? { student: record.student, expiresAt: session.expiresAt }
      : undefined;
  }

  async revokeSession(tokenHash: string): Promise<void> {
    this.sessions.delete(tokenHash);
  }
}

export class DevelopmentAuthRepository implements AuthRepository {
  private readonly memory = new InMemoryAuthRepository();
  private useMemory = false;

  constructor(private readonly postgres: AuthRepository) {}

  async createStudent(input: SignupInput, passwordHash: string): Promise<StudentProfile> {
    return this.useMemory
      ? this.memory.createStudent(input, passwordHash)
      : this.tryPostgres(
          () => this.postgres.createStudent(input, passwordHash),
          () => this.memory.createStudent(input, passwordHash),
        );
  }

  async findStudentByEmail(email: string) {
    return this.useMemory
      ? this.memory.findStudentByEmail(email)
      : this.tryPostgres(
          () => this.postgres.findStudentByEmail(email),
          () => this.memory.findStudentByEmail(email),
        );
  }

  async createSession(studentId: string, tokenHash: string, expiresAt: Date): Promise<void> {
    return this.useMemory
      ? this.memory.createSession(studentId, tokenHash, expiresAt)
      : this.tryPostgres(
          () => this.postgres.createSession(studentId, tokenHash, expiresAt),
          () => this.memory.createSession(studentId, tokenHash, expiresAt),
        );
  }

  async findSession(tokenHash: string) {
    return this.useMemory
      ? this.memory.findSession(tokenHash)
      : this.tryPostgres(
          () => this.postgres.findSession(tokenHash),
          () => this.memory.findSession(tokenHash),
        );
  }

  async revokeSession(tokenHash: string): Promise<void> {
    return this.useMemory
      ? this.memory.revokeSession(tokenHash)
      : this.tryPostgres(
          () => this.postgres.revokeSession(tokenHash),
          () => this.memory.revokeSession(tokenHash),
        );
  }

  private async tryPostgres<T>(
    postgresOperation: () => Promise<T>,
    fallback: () => Promise<T>,
  ): Promise<T> {
    try {
      return await postgresOperation();
    } catch {
      this.useMemory = true;
      return fallback();
    }
  }
}

const toStudent = (row: {
  id: string;
  name: string;
  email: string;
  grade: string;
  created_at: Date;
}): StudentProfile => ({
  id: row.id,
  name: row.name,
  email: row.email,
  grade: row.grade,
  createdAt: row.created_at.toISOString(),
});
