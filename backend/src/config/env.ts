import 'dotenv/config';

const requiredNumber = (value: string | undefined, fallback: number): number => {
  const parsed = Number(value ?? fallback);
  return Number.isFinite(parsed) ? parsed : fallback;
};

const configuredSecret = (value: string | undefined): string | undefined => {
  const secret = value?.trim();
  return !secret || secret === 'replace-with-secret' ? undefined : secret;
};

export type AppConfig = {
  nodeEnv: string;
  port: number;
  aiProvider: string;
  aiBaseUrl: string;
  aiModel: string;
  aiApiKey?: string;
  corsOrigins: string[];
  databaseUrl?: string;
  authSessionSecret?: string;
  authSessionTtlDays?: number;
};

export const loadConfig = (): AppConfig => ({
  nodeEnv: process.env.NODE_ENV ?? 'development',
  port: requiredNumber(process.env.PORT, 3000),
  aiProvider: process.env.AI_PROVIDER ?? 'disabled',
  aiBaseUrl: process.env.AI_BASE_URL ?? 'https://api.openai.com/v1',
  aiModel: process.env.AI_MODEL ?? 'gpt-4o-mini',
  aiApiKey: configuredSecret(process.env.AI_API_KEY),
  databaseUrl: configuredSecret(process.env.DATABASE_URL ?? process.env.SUPABASE_DB_URL ?? process.env.POSTGRES_URL),
  authSessionSecret: configuredSecret(process.env.AUTH_SESSION_SECRET),
  authSessionTtlDays: requiredNumber(process.env.AUTH_SESSION_TTL_DAYS, 30),
  corsOrigins: (process.env.CORS_ORIGINS ?? 'http://localhost:3000')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
});
