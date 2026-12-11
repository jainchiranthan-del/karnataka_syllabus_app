import { findChapter, findConcept, reviewedConcepts } from '../data/seed.js';
import type { Concept } from '../domain/types.js';

export interface ConceptRepository {
  listConcepts(): Concept[];
  getConcept(conceptId: string): Concept | undefined;
  getChapter(chapterId: string): Concept[];
}

export class InMemoryConceptRepository implements ConceptRepository {
  listConcepts(): Concept[] {
    return [...reviewedConcepts];
  }

  getConcept(conceptId: string): Concept | undefined {
    return findConcept(conceptId);
  }

  getChapter(chapterId: string): Concept[] {
    return findChapter(chapterId);
  }
}
