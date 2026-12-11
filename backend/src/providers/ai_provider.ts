import type { AiProvider, AiTutorRequest, AiTutorResponse } from '../domain/types.js';

export type { AiProvider, AiTutorRequest, AiTutorResponse };

export class AiProviderError extends Error {
  constructor(message = 'AI provider request failed.') {
    super(message);
    this.name = 'AiProviderError';
  }
}
