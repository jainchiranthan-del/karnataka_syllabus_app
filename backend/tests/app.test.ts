import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { createApp } from '../src/app.js';
import type { AiProvider, AiTutorRequest, AiTutorResponse } from '../src/domain/types.js';
import { AiProviderError } from '../src/providers/ai_provider.js';

const config = {
  nodeEnv: 'development',
  port: 0,
  aiProvider: 'disabled',
  aiBaseUrl: 'https://example.test',
  aiModel: 'test-model',
  corsOrigins: ['http://localhost:3000'],
};

class FakeProvider implements AiProvider {
  constructor(
    private readonly result: AiTutorResponse | Error,
  ) {}

  async complete(_request: AiTutorRequest): Promise<AiTutorResponse> {
    if (this.result instanceof Error) throw this.result;
    return this.result;
  }
}

describe('KAEdu backend foundation', () => {
  it('allows dynamic localhost origins during development', async () => {
    const response = await request(createApp({ config }))
      .get('/health')
      .set('Origin', 'http://localhost:52321');

    expect(response.headers['access-control-allow-origin']).toBe('http://localhost:52321');
  });

  it('handles development preflight requests for localhost', async () => {
    const response = await request(createApp({ config }))
      .options('/api/v1/auth/signup')
      .set('Origin', 'http://127.0.0.1:52321')
      .set('Access-Control-Request-Method', 'POST')
      .set('Access-Control-Request-Headers', 'content-type');

    expect(response.status).toBe(204);
    expect(response.headers['access-control-allow-origin']).toBe('http://127.0.0.1:52321');
  });

  it('rejects non-localhost origins in development', async () => {
    const response = await request(createApp({ config }))
      .get('/health')
      .set('Origin', 'http://example.com');

    expect(response.headers['access-control-allow-origin']).toBeUndefined();
  });

  it('allows an explicitly configured origin in production', async () => {
    const response = await request(createApp({
      config: { ...config, nodeEnv: 'production' },
    }))
      .get('/health')
      .set('Origin', 'http://localhost:3000');

    expect(response.headers['access-control-allow-origin']).toBe('http://localhost:3000');
  });

  it('rejects dynamic localhost origins in production', async () => {
    const response = await request(createApp({
      config: { ...config, nodeEnv: 'production' },
    }))
      .get('/health')
      .set('Origin', 'http://localhost:52321');

    expect(response.headers['access-control-allow-origin']).toBeUndefined();
  });

  it('returns health status', async () => {
    const response = await request(createApp({ config })).get('/health');
    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: 'ok', service: 'kaedu-backend' });
  });

  it('lists the reviewed seed concepts', async () => {
    const response = await request(createApp({ config })).get('/api/v1/concepts');
    expect(response.status).toBe(200);
    expect(response.body.data).toHaveLength(5);
    expect(response.body.data[0].conceptId).toBe('9|Science|Electricity|SIUnitsOfCurrent');
  });

  it('retrieves a concept by canonical ID', async () => {
    const response = await request(createApp({ config })).get(
      '/api/v1/concepts/9%7CScience%7CElectricity%7CSIUnitsOfCurrent',
    );
    expect(response.status).toBe(200);
    expect(response.body.data.conceptName).toBe('SI units of current');
  });

  it('returns 404 for an unknown concept', async () => {
    const response = await request(createApp({ config })).get('/api/v1/concepts/unknown');
    expect(response.status).toBe(404);
  });

  it('retrieves a seeded chapter', async () => {
    const response = await request(createApp({ config })).get('/api/v1/chapters/Electricity');
    expect(response.status).toBe(200);
    expect(response.body.data.concepts).toHaveLength(1);
  });

  it('rejects an invalid AI request', async () => {
    const response = await request(createApp({ config }))
      .post('/api/v1/ai/chat')
      .send({ studentMessage: '' });
    expect(response.status).toBe(400);
    expect(response.body.error).toBe('Invalid AI request.');
  });

  it('returns a normalized AI response from an injected provider', async () => {
    const app = createApp({
      config,
      aiProvider: new FakeProvider({ content: 'Tutor answer', provider: 'fake' }),
    });
    const response = await request(app)
      .post('/api/v1/ai/chat')
      .send({
        studentMessage: 'Explain current.',
        grade: '9th Grade',
        conceptId: '9|Science|Electricity|SIUnitsOfCurrent',
      });
    expect(response.status).toBe(200);
    expect(response.body).toEqual({ data: { content: 'Tutor answer', provider: 'fake' } });
  });

  it('returns 503 when no AI provider is configured', async () => {
    const response = await request(createApp({ config }))
      .post('/api/v1/ai/chat')
      .send({ studentMessage: 'Explain current.' });
    expect(response.status).toBe(503);
    expect(response.body.error).toBe('AI provider is not configured.');
  });

  it('sanitizes provider failures', async () => {
    const app = createApp({
      config,
      aiProvider: new FakeProvider(new AiProviderError('provider unavailable')),
    });
    const response = await request(app)
      .post('/api/v1/ai/chat')
      .send({ studentMessage: 'Explain current.' });
    expect(response.status).toBe(502);
    expect(response.body.error).toBe('provider unavailable');
    expect(response.body.error).not.toContain('secret');
  });

  it('sanitizes unknown provider errors', async () => {
    const app = createApp({
      config,
      aiProvider: new FakeProvider(new Error('private provider secret')),
    });
    const response = await request(app)
      .post('/api/v1/ai/chat')
      .send({ studentMessage: 'Explain current.' });
    expect(response.status).toBe(502);
    expect(response.body.error).toBe('AI provider request failed.');
    expect(response.body.error).not.toContain('private');
  });
});
