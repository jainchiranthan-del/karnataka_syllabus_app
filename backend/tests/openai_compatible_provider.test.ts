import { describe, expect, it } from 'vitest';
import { OpenAiCompatibleProvider, type FetchLike } from '../src/providers/openai_compatible_provider.js';

const response = (payload: unknown, ok = true, status = 200) => ({
  ok,
  status,
  json: async () => payload,
});

describe('OpenAiCompatibleProvider', () => {
  it('uses the configured OpenRouter chat completions contract', async () => {
    let endpoint = '';
    let init: Parameters<FetchLike>[1];
    const fetcher: FetchLike = async (input, requestInit) => {
      endpoint = input;
      init = requestInit;
      return response({ choices: [{ message: { content: 'Tutor answer' } }] });
    };
    const provider = new OpenAiCompatibleProvider(
      'https://openrouter.ai/api/v1',
      'openrouter/free',
      'test-key',
      fetcher,
    );

    await expect(provider.complete({ studentMessage: 'Explain current.' })).resolves.toEqual({
      content: 'Tutor answer',
      provider: 'openai-compatible',
    });

    expect(endpoint).toBe('https://openrouter.ai/api/v1/chat/completions');
    expect(init?.method).toBe('POST');
    expect(init?.headers).toEqual({
      'Content-Type': 'application/json',
      Authorization: 'Bearer test-key',
    });
    expect(JSON.parse(init?.body ?? '{}')).toMatchObject({
      model: 'openrouter/free',
      messages: [{ role: 'system' }, { role: 'user', content: 'Explain current.' }],
    });
  });
});