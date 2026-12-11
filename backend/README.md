# KAEdu Backend Foundation

A separate Node.js/TypeScript/Express backend foundation for KAEdu. It is designed to become the secure boundary between Flutter and production AI providers.

## Architecture

```text
Flutter app --HTTPS--> KAEdu Backend --secret server-side--> AI provider
                              |
                              +--> PostgreSQL curriculum data
                              +--> Cloud file storage (future)
```

The current API uses an in-memory reviewed curriculum catalog for deterministic retrieval and tests. PostgreSQL schema and seed scripts are provided, but the Flutter app and API are not migrated to PostgreSQL in this phase.

## Local setup

Requirements:

- Node.js 20+
- npm
- PostgreSQL 15+ for database work

```text
npm install
copy .env.example .env
npm run build
npm test
npm run dev
```

Do not commit `.env`. The example file contains placeholders only.

## Render deployment

The Render build installs development dependencies because the TypeScript
configuration includes the test sources and their type definitions:

```text
npm ci --include=dev && npm run build
```

Use `npm start` as the start command and `/health` as the health check path.
These settings are also defined in `render.yaml`. If the existing Render
service is configured in the dashboard rather than from a Blueprint, set its
Build Command to the command above.

## Environment variables

- `NODE_ENV`: runtime environment
- `PORT`: HTTP port, default `3000`
- `DATABASE_URL`: PostgreSQL connection string
- `AI_PROVIDER`: `openai-compatible` or `disabled`
- `AI_BASE_URL`: provider base URL, without `/chat/completions`
- `AI_MODEL`: configured provider model
- `AI_API_KEY`: server-only provider secret
- `CORS_ORIGINS`: comma-separated explicit allowed origins
- `AUTH_SESSION_TTL_DAYS`: server-side session lifetime, default `30`

The server never returns `AI_API_KEY` and provider errors are sanitized.

## Database setup

```text
npm run db:migrate
npm run db:seed
```

The SQL creates stable-ID tables for grades, subjects, chapters, concepts, questions, and learning resources. The initial seed contains only the five existing reviewed Class 9 Science concepts from the Flutter registry.

## API endpoints

- `GET /health`
- `GET /api/v1/concepts`
- `GET /api/v1/concepts/:conceptId`
- `GET /api/v1/chapters/:chapterId`
- `POST /api/v1/ai/chat`
- `POST /api/v1/auth/signup`
- `POST /api/v1/auth/login`
- `POST /api/v1/auth/logout`
- `GET /api/v1/auth/me`

The AI request accepts `studentMessage`, optional `conversationHistory`, grade, subject, chapter, concept ID, Learning DNA context, language, and response preferences. The backend deterministically retrieves the best matching reviewed concept, question, and resource, then passes that structured grounding context to the provider. If no match exists, the provider receives an explicit no-context instruction rather than invented curriculum content. No public write endpoints exist.

## Curriculum grounding prototype

`CurriculumRetriever` first honors an exact canonical concept ID. Without one, it scores the existing five reviewed Class 9 Science concepts using supplied grade, subject, chapter, and question terms. Ties are resolved by canonical concept ID. The provider receives a trusted tutor system instruction followed by reference-only curriculum data; conversation-provided system messages are ignored by the OpenAI-compatible adapter.

This is a deterministic retrieval prototype, not production RAG. It has no embeddings, vector database, PDF text extraction, PostgreSQL runtime repository, or guarantee of answer correctness.

## Testing

Tests use Supertest and Vitest with an injected fake provider. They do not require PostgreSQL, an API key, or real AI network requests.

```text
npm test
```

## Security notes

- Secrets are loaded from environment variables.
- `.env` is ignored by Git.
- API keys are used only in the backend provider adapter.
- Provider response bodies are not returned on errors.
- CORS uses an explicit origin allowlist.
- Request JSON has a 256 KB limit.
- Authentication sessions use opaque bearer tokens; only token hashes are stored in PostgreSQL.
- Passwords are hashed with bcrypt and plaintext passwords are never stored.
- Configure `DATABASE_URL` and run the schema migration before enabling authentication.
- This repository does not claim a cloud authentication connection is live until deployment credentials and a real migration are configured and tested.
