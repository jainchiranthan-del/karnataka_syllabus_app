import type { GroundingContext } from '../domain/grounding.js';
import type { AiTutorRequest } from '../domain/types.js';
import type { CurriculumRepository } from '../repositories/curriculum_repository.js';

export class CurriculumRetriever {
  constructor(private readonly repository: CurriculumRepository) {}

  retrieve(request: AiTutorRequest): GroundingContext | undefined {
    if (request.conceptId) {
      return this.contextFor(request.conceptId);
    }

    const query = normalize(request.studentMessage);
    let best: { conceptId: string; score: number } | undefined;
    for (const concept of this.repository.listConcepts()) {
      let score = 0;
      if (request.grade && normalize(request.grade).includes(String(concept.grade))) score += 5;
      if (request.subject && normalize(request.subject) === normalize(concept.subject)) score += 4;
      if (request.chapter && normalize(request.chapter) === normalize(concept.chapter)) score += 4;
      for (const token of query.split(' ').filter((item) => item.length > 2)) {
        if (normalize(concept.conceptName).includes(token)) score += 3;
        if (normalize(concept.chapter).includes(token)) score += 2;
      }
      if (score > 0 && (!best || score > best.score || (score === best.score && concept.conceptId < best.conceptId))) {
        best = { conceptId: concept.conceptId, score };
      }
    }
    return best ? this.contextFor(best.conceptId) : undefined;
  }

  private contextFor(conceptId: string): GroundingContext | undefined {
    const concept = this.repository.getConcept(conceptId);
    if (!concept) return undefined;
    return {
      conceptId: concept.conceptId,
      conceptName: concept.conceptName,
      grade: concept.grade,
      subject: concept.subject,
      chapter: concept.chapter,
      question: this.repository.getQuestionForConcept(concept.conceptId),
      resource: this.repository.getResourceForConcept(concept.conceptId),
    };
  }
}

const normalize = (value: string): string =>
  value.toLowerCase().replace(/[^a-z0-9 ]/g, ' ').replace(/\s+/g, ' ').trim();
