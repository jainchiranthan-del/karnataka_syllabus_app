import { describe, expect, it } from 'vitest';
import { GeminiProvider, type GeminiFetchLike } from '../src/providers/gemini_provider.js';

const response = (payload: unknown, ok = true, status = 200) => ({
  ok,
  status,
  json: async () => payload,
});

describe('GeminiProvider', () => {
  it('uses Gemini generateContent and preserves tutor grounding', async () => {
    let endpoint = '';
    let requestBody: Record<string, unknown> | undefined;
    const fetcher: GeminiFetchLike = async (input, init) => {
      endpoint = input;
      requestBody = JSON.parse(init?.body ?? '{}') as Record<string, unknown>;
      return response({
        candidates: [{ content: { parts: [{ text: 'Current is measured in amperes.' }] } }],
      });
    };
    const provider = new GeminiProvider(
      'https://generativelanguage.googleapis.com/v1beta/openai/',
      'gemini-2.5-flash-lite',
      'test-key',
      fetcher,
    );

    const result = await provider.complete({
      studentMessage: 'What is current?',
      systemInstruction: 'Teach clearly.',
      groundingContext: { conceptId: 'current', conceptName: 'Electric current' } as never,
      learningDnaContext: { confidence: 'developing' },
    });

    expect(result).toEqual({ content: 'Current is measured in amperes.', provider: 'gemini' });
    expect(endpoint).toBe(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-lite:generateContent?key=test-key',
    );
    expect(requestBody).toBeDefined();
    expect(requestBody?.systemInstruction).toEqual({ parts: [{ text: 'Teach clearly.' }] });
    expect(requestBody?.contents).toEqual([
      {
        role: 'user',
        parts: [{ text: expect.stringContaining('Electric current') }],
      },
    ]);
  });

  it('requests JSON for teach-back evaluation and parses the native response', async () => {
    let requestBody: Record<string, unknown> | undefined;
    const fetcher: GeminiFetchLike = async (_input, init) => {
      requestBody = JSON.parse(init?.body ?? '{}') as Record<string, unknown>;
      return response({
        candidates: [{ content: { parts: [{ text: '{"level":"goodUnderstanding"}' }] } }],
      });
    };
    const provider = new GeminiProvider('https://generativelanguage.googleapis.com/v1beta', 'model', 'key', fetcher);

    await expect(provider.evaluateTeachBack({
      conceptId: 'science|current',
      conceptName: 'Current',
      grade: '6',
      subject: 'Science',
      chapter: 'Electricity',
      studentExplanation: 'Current is charge flow.',
    })).resolves.toEqual({ level: 'goodUnderstanding' });
    expect(requestBody?.generationConfig).toEqual({ responseMimeType: 'application/json' });
  });

  it('identifies authentication failures without exposing the upstream body', async () => {
    const fetcher: GeminiFetchLike = async (_input, init) => {
      expect(init?.headers).not.toHaveProperty('Authorization');
      return response({ error: { message: 'invalid key details' } }, false, 401);
    };
    const provider = new GeminiProvider('https://generativelanguage.googleapis.com/v1beta', 'model', 'key', fetcher);

    await expect(provider.complete({ studentMessage: 'Explain current.' }))
      .rejects.toThrow('AI provider authentication failed. Check AI_API_KEY and Gemini API access.');
    await expect(provider.complete({ studentMessage: 'Explain current.' }))
      .rejects.not.toThrow('invalid key details');
  });

  it('identifies malformed requests without exposing the upstream body', async () => {
    const fetcher: GeminiFetchLike = async () => response({ error: { message: 'secret details' } }, false, 400);
    const provider = new GeminiProvider('https://generativelanguage.googleapis.com/v1beta', 'model', 'key', fetcher);

    await expect(provider.complete({ studentMessage: 'Explain current.' }))
      .rejects.toThrow('AI provider rejected the request with HTTP 400.');
    await expect(provider.complete({ studentMessage: 'Explain current.' }))
      .rejects.not.toThrow('secret details');
  });

  it('rejects missing API keys before making a request', async () => {
    let called = false;
    const fetcher: GeminiFetchLike = async () => {
      called = true;
      return response({});
    };
    const provider = new GeminiProvider('https://generativelanguage.googleapis.com/v1beta', 'model', undefined, fetcher);

    await expect(provider.complete({ studentMessage: 'Explain current.' }))
      .rejects.toThrow('AI provider is not configured.');
    expect(called).toBe(false);
  });
});