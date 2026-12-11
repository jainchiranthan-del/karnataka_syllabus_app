export type StudentProfile = {
  id: string;
  name: string;
  email: string;
  grade: string;
  createdAt: string;
};

export type AuthSession = {
  token: string;
  student: StudentProfile;
  expiresAt: string;
};

export type AuthCredentials = {
  email: string;
  password: string;
};

export type SignupInput = AuthCredentials & {
  name: string;
  grade: string;
};

export interface AuthRepository {
  createStudent(input: SignupInput, passwordHash: string): Promise<StudentProfile>;
  findStudentByEmail(email: string): Promise<{ student: StudentProfile; passwordHash: string } | undefined>;
  createSession(studentId: string, tokenHash: string, expiresAt: Date): Promise<void>;
  findSession(tokenHash: string): Promise<{ student: StudentProfile; expiresAt: Date } | undefined>;
  revokeSession(tokenHash: string): Promise<void>;
}
