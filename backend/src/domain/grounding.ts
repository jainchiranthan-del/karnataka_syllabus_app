export type GroundingQuestion = {
  questionId: string;
  questionText: string;
  options: string[];
  correctAnswer: string;
  difficulty: string;
  sourceReference: string;
};

export type GroundingResource = {
  resourceId: string;
  resourceType: string;
  title: string;
  uri: string;
};

export type GroundingContext = {
  conceptId: string;
  conceptName: string;
  grade: number;
  subject: string;
  chapter: string;
  question?: GroundingQuestion;
  resource?: GroundingResource;
};
