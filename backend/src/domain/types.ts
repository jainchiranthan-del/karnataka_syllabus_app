import type { GroundingContext } from './grounding.js';
import type { TeachBackRequest } from './teach_back.js';

export type Concept = {
  conceptId: string;
  grade: number;
  subject: string;
  chapterId: string;
  chapter: string;
  conceptName: string;
  difficulty: string;
  reviewStatus: string;
  sourceReference: string;
};

export type AiTutorMessage = {
  role: 'user' | 'assistant' | 'system';
  content: string;
};

export type AiTutorRequest = {
  studentMessage: string;
  conversationHistory?: AiTutorMessage[];
  grade?: string;
  subject?: string;
  chapter?: string;
  conceptId?: string;
  learningDnaContext?: Record<string, unknown>;
  language?: string;
  responsePreferences?: Record<string, unknown>;
  systemInstruction?: string;
  groundingContext?: GroundingContext;
};

export type AiTutorResponse = {
  content: string;
  provider: string;
};

export type AiProvider = {
  complete(request: AiTutorRequest): Promise<AiTutorResponse>;
};

export type TeachBackAiProvider = {
  evaluateTeachBack(request: TeachBackRequest): Promise<unknown>;
};
