import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { config as loadEnv } from 'dotenv';
import { Pool } from 'pg';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const backendDir = path.resolve(__dirname, '..');

loadEnv({ path: path.join(backendDir, '.env') });

const action = process.argv[2];
const connectionString = process.env.DATABASE_URL ?? process.env.DDATABASE_URL ?? process.env.SUPABASE_DB_URL ?? process.env.POSTGRES_URL;

if (!connectionString) {
  console.error('Database setup failed: DATABASE_URL is not configured in the backend .env file.');
  process.exit(1);
}

const sqlFile = action === 'seed' ? 'db/seed.sql' : 'db/schema.sql';
const filePath = path.join(backendDir, sqlFile);

const redactConnectionTarget = (value: string): string => {
  try {
    const parsed = new URL(value);
    return parsed.hostname ? parsed.hostname : 'configured database host';
  } catch {
    return 'configured database host';
  }
};

const sanitizeError = (message: string): string => {
  const withoutPassword = message.replace(/\b(password|passwd|pwd)\s*[:=]\s*[^\s,;]+/gi, 'password=***');
  const withoutUrl = withoutPassword.replace(/postgresql:\/\/[^\s'"`]+/gi, 'postgresql://***');
  return withoutUrl
    .replace(/\b(token|secret|api[_-]?key)\s*[:=]\s*[^\s,;]+/gi, '$1=***')
    .trim();
};

const splitSqlStatements = (sql: string): string[] => {
  const statements: string[] = [];
  let current = '';
  let quote: "'" | '"' | null = null;
  let inLineComment = false;
  let inBlockComment = false;

  for (let i = 0; i < sql.length; i += 1) {
    const char = sql[i];
    const next = sql[i + 1] ?? '';

    if (inLineComment) {
      if (char === '\n') {
        inLineComment = false;
      }
      current += char;
      continue;
    }

    if (inBlockComment) {
      if (char === '*' && next === '/') {
        inBlockComment = false;
        current += char + next;
        i += 1;
      } else {
        current += char;
      }
      continue;
    }

    if (quote) {
      current += char;
      if (char === quote && sql[i - 1] !== '\\') {
        quote = null;
      }
      continue;
    }

    if (char === '-' && next === '-') {
      inLineComment = true;
      current += char + next;
      i += 1;
      continue;
    }

    if (char === '/' && next === '*') {
      inBlockComment = true;
      current += char + next;
      i += 1;
      continue;
    }

    if (char === "'" || char === '"') {
      quote = char as "'" | '"';
      current += char;
      continue;
    }

    if (char === ';') {
      const statement = current.trim();
      if (statement) {
        statements.push(statement);
      }
      current = '';
      continue;
    }

    current += char;
  }

  const trailing = current.trim();
  if (trailing) {
    statements.push(trailing);
  }

  return statements;
};

const run = async () => {
  const sql = await fs.readFile(filePath, 'utf8');
  const targetLabel = action === 'seed' ? 'database seed' : 'database migration';
  const pool = new Pool({
    connectionString,
    max: 1,
    ssl: { rejectUnauthorized: false },
    statement_timeout: 30_000,
  });

  try {
    await pool.query('SELECT 1');
    const statements = splitSqlStatements(sql);
    for (const statement of statements) {
      await pool.query(statement);
    }
    console.log(`${targetLabel} succeeded for ${redactConnectionTarget(connectionString)}.`);
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.error(`Database setup failed: ${sanitizeError(message)}`);
    process.exit(1);
  } finally {
    await pool.end();
  }
};

void run();
