import type { Concept } from '../domain/types.js';

export const reviewedConcepts: Concept[] = [
  {
    conceptId: '9|Science|Electricity|SIUnitsOfCurrent',
    grade: 9,
    subject: 'Science',
    chapterId: 'Electricity',
    chapter: 'Electricity',
    conceptName: 'SI units of current',
    difficulty: 'Easy',
    reviewStatus: 'reviewed',
    sourceReference: 'Existing class9_quiz.dart question: SI unit of electric current',
  },
  {
    conceptId: '9|Science|TransportationInPlants|Transpiration',
    grade: 9,
    subject: 'Science',
    chapterId: 'TransportationInPlants',
    chapter: 'Transportation in Plants',
    conceptName: 'Transpiration',
    difficulty: 'Medium',
    reviewStatus: 'reviewed',
    sourceReference: 'Existing class9_quiz.dart question: plant water loss',
  },
  {
    conceptId: '9|Science|StructureOfTheAtom|AtomicNumberOfCarbon',
    grade: 9,
    subject: 'Science',
    chapterId: 'StructureOfTheAtom',
    chapter: 'Structure of the Atom',
    conceptName: 'Atomic number of carbon',
    difficulty: 'Medium',
    reviewStatus: 'reviewed',
    sourceReference: 'Existing class9_quiz.dart question: carbon atomic number',
  },
  {
    conceptId: '9|Science|AcidsBasesAndSalts|NeutralPH',
    grade: 9,
    subject: 'Science',
    chapterId: 'AcidsBasesAndSalts',
    chapter: 'Acids, Bases and Salts',
    conceptName: 'Neutral pH',
    difficulty: 'Easy',
    reviewStatus: 'reviewed',
    sourceReference: 'Existing class9_quiz.dart question: neutral solution pH',
  },
  {
    conceptId: '9|Science|TheHumanEye|IrisAndLightControl',
    grade: 9,
    subject: 'Science',
    chapterId: 'TheHumanEye',
    chapter: 'The Human Eye',
    conceptName: 'Iris and light control',
    difficulty: 'Medium',
    reviewStatus: 'reviewed',
    sourceReference: 'Existing class9_quiz.dart question: eye light control',
  },
];

export const findConcept = (conceptId: string): Concept | undefined =>
  reviewedConcepts.find((concept) => concept.conceptId === conceptId);

export const findChapter = (chapterId: string): Concept[] =>
  reviewedConcepts.filter((concept) => concept.chapterId === chapterId);
