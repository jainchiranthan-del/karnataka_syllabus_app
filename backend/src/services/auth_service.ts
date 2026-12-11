import { createHash, randomBytes } from 'node:crypto';
import bcrypt from 'bcryptjs';
import type {
  AuthCredentials,
  AuthRepository,
  AuthSession,
  SignupInput,
  StudentProfile,
} from '../domain/auth.js';

export class AuthServiceError extends Error {
  constructor(
    message: string,
    readonly statusCode = 400,
  ) {
    super(message);
    this.name = 'AuthServiceError';
  }
}
const normalizeEmail = (email: string): string => email.trim().toLowerCase();
const normalizeGrade = (grade: string): string => {
  const match = grade.trim().match(/^(?:class\s*)?(6|7|8|9|10)(?:st|th|nd|rd)?(?:\s*grade)?$/i);
  if (!match) throw new AuthServiceError('Grade must be Class 6 through Class 10.');
  return match[1];
};
const displayGrade = (grade: string): string => /^\d+$/.test(grade) ? `Class ${grade}` : grade;
const hashToken = (token: string, sessionSecret?: string): string => {
  const secret = sessionSecret?.trim();
  const material = secret ? `${secret}:${token}` : token;
  return createHash('sha256').update(material).digest('hex');
};

export const validateSignup = (input: SignupInput): SignupInput => {
  const name = input.name.trim();
  const email = normalizeEmail(input.email);
  const password = input.password;
  const grade = normalizeGrade(input.grade);
  if (name.length < 1 || name.length > 120) throw new AuthServiceError('Name must be between 1 and 120 characters.');
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 254) {
    throw new AuthServiceError('Enter a valid email address.');
  }
  if (password.length < 8 || password.length > 128) throw new AuthServiceError('Password must be between 8 and 128 characters.');
  return { name, email, password, grade };
};

export const validateLogin = (input: AuthCredentials): AuthCredentials => {
  const email = normalizeEmail(input.email);
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new AuthServiceError('Enter a valid email address.');
  if (!input.password) throw new AuthServiceError('Password is required.');
  return { email, password: input.password };
};

export class AuthService {
  constructor(
    private readonly repository: AuthRepository,
    private readonly sessionTtlMs = 1000 * 60 * 60 * 24 * 30,
    private readonly sessionSecret?: string,
  ) {}

  async signup(input: SignupInput): Promise<AuthSession> {
    const valid = validateSignup(input);
    const existing = await this.repository.findStudentByEmail(valid.email);
    if (existing) throw new AuthServiceError('An account with that email already exists.', 409);
    const passwordHash = await bcrypt.hash(valid.password, 12);
    const student = await this.repository.createStudent(valid, passwordHash);
    return this.startSession(student);
  }

  async login(input: AuthCredentials): Promise<AuthSession> {
    const valid = validateLogin(input);
    const record = await this.repository.findStudentByEmail(valid.email);
    if (!record || !(await bcrypt.compare(valid.password, record.passwordHash))) {
      throw new AuthServiceError('Invalid email or password.', 401);
    }
    return this.startSession(record.student);
  }

  async authenticate(token: string | undefined): Promise<StudentProfile> {
    if (!token?.trim()) throw new AuthServiceError('Authentication required.', 401);
    const session = await this.repository.findSession(hashToken(token, this.sessionSecret));
    if (!session || session.expiresAt.getTime() <= Date.now()) {
      throw new AuthServiceError('Session expired. Please log in again.', 401);
    }
    return { ...session.student, grade: displayGrade(session.student.grade) };
  }

  async logout(token: string | undefined): Promise<void> {
    if (token?.trim()) await this.repository.revokeSession(hashToken(token, this.sessionSecret));
  }

  private async startSession(student: StudentProfile): Promise<AuthSession> {
    const token = randomBytes(32).toString('base64url');
    const expiresAt = new Date(Date.now() + this.sessionTtlMs);
    await this.repository.createSession(student.id, hashToken(token, this.sessionSecret), expiresAt);
    return { token, student: { ...student, grade: displayGrade(student.grade) }, expiresAt: expiresAt.toISOString() };
  }
}
