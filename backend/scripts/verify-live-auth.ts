import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { config as loadEnv } from 'dotenv';
import { Pool } from 'pg';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const backendDir = path.resolve(__dirname, '..');

loadEnv({ path: path.join(backendDir, '.env') });

const baseUrl = 'http://localhost:3000';
const connectionString = process.env.DATABASE_URL;
if (!connectionString) {
  console.error('Missing DATABASE_URL.');
  process.exit(1);
}

const pool = new Pool({
  connectionString,
  ssl: { rejectUnauthorized: false },
  max: 1,
  statement_timeout: 30_000,
});

const sanitizeText = (message: string): string =>
  String(message)
    .replace(/(postgresql:\/\/)[^\s"'`]+/gi, 'postgresql://***')
    .replace(/(password=)[^\s;]+/gi, 'password=***')
    .replace(/(Authorization: Bearer )[A-Za-z0-9._~+\-/]+=*/gi, 'Authorization: Bearer ***')
    .replace(/(token\"?:\s*\")[^\"]+/gi, 'token":"***')
    .replace(/(password_hash\"?:\s*\")[^\"]+/gi, 'password_hash":"***')
    .replace(/(token_hash\"?:\s*\")[^\"]+/gi, 'token_hash":"***');

const normalizeGrade = (grade: string): string => grade.trim();

const makeRequest = async (path: string, init?: RequestInit) => {
  const response = await fetch(`${baseUrl}${path}`, init);
  const rawText = await response.text();
  let json: unknown = null;
  try {
    json = rawText ? JSON.parse(rawText) : null;
  } catch {
    json = rawText;
  }
  return { response, json };
};

const main = async () => {
  const email = `kaedu-live-test-${Date.now()}@example.com`;
  const password = 'TempPass123!';

  try {
    const signupRequest = await makeRequest('/api/v1/auth/signup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        name: 'Live Test Student',
        email,
        password,
        grade: 'Class 8',
      }),
    });

    const signupBody = signupRequest.json as Record<string, unknown>;
    const signupStatus = signupRequest.response.status;
    const signupToken = typeof signupBody?.data === 'object' && signupBody.data && 'token' in signupBody.data ? String((signupBody.data as Record<string, unknown>).token) : '';
    const signupStudent = typeof signupBody?.data === 'object' && signupBody.data && 'student' in signupBody.data ? (signupBody.data as Record<string, unknown>).student : null;
    const signupOk = signupStatus === 201 && signupToken.length > 0 && signupStudent && !JSON.stringify(signupBody).includes('password_hash') && !JSON.stringify(signupBody).includes(password);

    const studentCheck = await pool.query<{ id: string; email: string; grade: string; password_hash: string }>(
      'SELECT id, email, grade, password_hash FROM students WHERE email = $1',
      [email],
    );
    const studentExists = studentCheck.rowCount === 1;

    const loginRequest = await makeRequest('/api/v1/auth/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password }),
    });

    const loginBody = loginRequest.json as Record<string, unknown>;
    const loginStatus = loginRequest.response.status;
    const loginToken = typeof loginBody?.data === 'object' && loginBody.data && 'token' in loginBody.data ? String((loginBody.data as Record<string, unknown>).token) : '';
    const loginOk = loginStatus === 200 && loginToken.length > 0 && !JSON.stringify(loginBody).includes('password_hash') && !JSON.stringify(loginBody).includes(password);

    const meRequest = loginToken
      ? await makeRequest('/api/v1/auth/me', { headers: { Authorization: `Bearer ${loginToken}` } })
      : { response: { status: 0 }, json: { error: 'no token' } };

    const meBody = meRequest.json as Record<string, unknown>;
    const meStatus = meRequest.response.status;
    const meOk = meStatus === 200 && meBody?.data && (meBody.data as Record<string, unknown>).email === email;

    const logoutRequest = loginToken
      ? await makeRequest('/api/v1/auth/logout', { method: 'POST', headers: { Authorization: `Bearer ${loginToken}` } })
      : { response: { status: 0 }, json: { error: 'no token' } };

    const logoutStatus = logoutRequest.response.status;
    const logoutOk = logoutStatus === 204;

    const revokedCheck = studentCheck.rowCount === 1
      ? await pool.query<{ count: string }>(
          'SELECT COUNT(*)::text AS count FROM auth_sessions WHERE student_id = $1 AND revoked_at IS NOT NULL',
          [studentCheck.rows[0].id],
        )
      : { rows: [{ count: '0' }] };
    const sessionRevoked = revokedCheck.rows[0]?.count === '1' || revokedCheck.rows[0]?.count === '2';

    const afterLogoutRequest = loginToken
      ? await makeRequest('/api/v1/auth/me', { headers: { Authorization: `Bearer ${loginToken}` } })
      : { response: { status: 0 }, json: { error: 'no token' } };

    const afterLogoutStatus = afterLogoutRequest.response.status;
    const sessionStillValid = afterLogoutStatus !== 401;

    const cleanup = studentCheck.rowCount === 1
      ? await (async () => {
          const studentId = studentCheck.rows[0].id;
          await pool.query('DELETE FROM auth_sessions WHERE student_id = $1', [studentId]);
          return pool.query('DELETE FROM students WHERE id = $1', [studentId]);
        })()
      : null;

    const summary = {
      signupStatus,
      signupOk,
      studentExists,
      loginStatus,
      loginOk,
      meStatus,
      meOk,
      logoutStatus,
      logoutOk,
      sessionRevoked,
      afterLogoutStatus,
      sessionStillValid,
      cleanupDone: !!cleanup,
      cleanedStudentEmail: studentExists ? email : null,
    };

    if (!signupOk || !studentExists || !loginOk || !meOk || !logoutOk || !sessionRevoked || sessionStillValid) {
      console.error('AUTH_FLOW_FAILED');
      console.error(sanitizeText(JSON.stringify({
        signupBody,
        loginBody,
        meBody,
        logoutBody: logoutRequest.json,
        afterLogoutBody: afterLogoutRequest.json,
        summary,
      }, null, 2)));
      process.exit(1);
    }

    console.log(JSON.stringify(summary));
  } catch (error) {
    console.error('AUTH_FLOW_EXCEPTION');
    console.error(sanitizeText(String(error)));
    process.exit(1);
  } finally {
    await pool.end();
  }
};

void main();
