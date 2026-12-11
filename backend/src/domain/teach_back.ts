import type { GroundingContext } from './grounding.js';

export type TeachBackRequest = {
  conceptId: string;
  conceptName: string;
  grade: string;
  subject: string;
  chapter: string;
  studentExplanation: string;
  groundingContext?: GroundingContext;
  learningDnaContext?: Record<string, unknown>;
};

export type TeachBackEvaluation = {
  conceptId: string;
  level: 'needsClarification' | 'partialUnderstanding' | 'goodUnderstanding';
  confidence: number;
  strengths: string[];
  missingIdeas: string[];
  misconceptions: string[];
  feedback: string;
  nextStep: string;
  evaluatedBy: 'ai';
  timestamp: string;
};
