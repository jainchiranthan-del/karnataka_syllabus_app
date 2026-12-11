import { findChapter, findConcept, reviewedConcepts } from '../data/seed.js';
import type { GroundingQuestion, GroundingResource } from '../domain/grounding.js';
import type { Concept } from '../domain/types.js';

export interface CurriculumRepository {
  listConcepts(): Concept[];
  getConcept(conceptId: string): Concept | undefined;
  getChapter(chapterId: string): Concept[];
  getQuestionForConcept(conceptId: string): GroundingQuestion | undefined;
  getResourceForConcept(conceptId: string): GroundingResource | undefined;
}

const questions: GroundingQuestion[] = [
  {
    questionId: '9-science-q1',
    questionText: 'The SI unit of electric current is:',
    options: ['Volt', 'Ohm', 'Ampere', 'Watt'],
    correctAnswer: 'Ampere',
    difficulty: 'Easy',
    sourceReference: 'Existing class9_quiz.dart',
  },
  {
    questionId: '9-science-q2',
    questionText: 'The process by which plants lose water vapor is called:',
    options: ['Respiration', 'Transpiration', 'Photosynthesis', 'Digestion'],
    correctAnswer: 'Transpiration',
    difficulty: 'Medium',
    sourceReference: 'Existing class9_quiz.dart',
  },
  {
    questionId: '9-science-q3',
    questionText: 'The atomic number of carbon is:',
    options: ['4', '6', '8', '12'],
    correctAnswer: '6',
    difficulty: 'Medium',
    sourceReference: 'Existing class9_quiz.dart',
  },
  {
    questionId: '9-science-q4',
    questionText: 'The pH value of a neutral solution is:',
    options: ['0', '7', '10', '14'],
    correctAnswer: '7',
    difficulty: 'Easy',
    sourceReference: 'Existing class9_quiz.dart',
  },
  {
    questionId: '9-science-q5',
    questionText: 'Which part of the eye controls the amount of light entering?',
    options: ['Retina', 'Lens', 'Iris', 'Cornea'],
    correctAnswer: 'Iris',
    difficulty: 'Medium',
    sourceReference: 'Existing class9_quiz.dart',
  },
];

const resources: GroundingResource[] = [
  {
    resourceId: '9-science-pdf',
    resourceType: 'pdf',
    title: 'Existing Class 9 Science textbook reference',
    uri: 'assets/pdfs/kseeb-Class-9-science.pdf',
  },
];

const questionConceptIds = [
  '9|Science|Electricity|SIUnitsOfCurrent',
  '9|Science|TransportationInPlants|Transpiration',
  '9|Science|StructureOfTheAtom|AtomicNumberOfCarbon',
  '9|Science|AcidsBasesAndSalts|NeutralPH',
  '9|Science|TheHumanEye|IrisAndLightControl',
];

export class InMemoryCurriculumRepository implements CurriculumRepository {
  listConcepts(): Concept[] {
    return [...reviewedConcepts];
  }

  getConcept(conceptId: string): Concept | undefined {
    return findConcept(conceptId);
  }

  getChapter(chapterId: string): Concept[] {
    return findChapter(chapterId);
  }

  getQuestionForConcept(conceptId: string): GroundingQuestion | undefined {
    const index = questionConceptIds.indexOf(conceptId);
    return index < 0 ? undefined : questions[index];
  }

  getResourceForConcept(conceptId: string): GroundingResource | undefined {
    return this.getConcept(conceptId) ? resources[0] : undefined;
  }
}
