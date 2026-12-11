import '../data/quiz_data/class6_quiz.dart';
import '../data/quiz_data/class7_quiz.dart';
import '../data/quiz_data/class8_quiz.dart';
import '../data/quiz_data/class9_quiz.dart';
import '../data/quiz_data/class10_quiz.dart';
import '../models/quiz_question.dart';

class QuestionBankService {
  static List<QuizQuestion> getAllQuestions() {
    final questions = <QuizQuestion>[
      ...class6Questions,
      ...class7Questions,
      ...class8Questions,
      ...class9Questions,
      ...class10Questions,
    ];
    questions.addAll(_buildSupplementaryQuestions());
    return questions;
  }

  static List<QuizQuestion> getQuestionsForClass(int classLevel) {
    switch (classLevel) {
      case 6:
        return [
          ...class6Questions,
          ..._buildSupplementaryQuestions(forClass: 6),
        ];
      case 7:
        return [
          ...class7Questions,
          ..._buildSupplementaryQuestions(forClass: 7),
        ];
      case 8:
        return [
          ...class8Questions,
          ..._buildSupplementaryQuestions(forClass: 8),
        ];
      case 9:
        return [
          ...class9Questions,
          ..._buildSupplementaryQuestions(forClass: 9),
        ];
      case 10:
        return [
          ...class10Questions,
          ..._buildSupplementaryQuestions(forClass: 10),
        ];
      default:
        return getAllQuestions();
    }
  }

  static List<QuizQuestion> getQuestionsForSubject(
    int classLevel,
    String subject,
  ) {
    return getQuestionsForClass(classLevel)
        .where(
          (question) => question.subject.toLowerCase() == subject.toLowerCase(),
        )
        .toList();
  }

  static List<QuizQuestion> getRandomQuestions({
    required int classLevel,
    int limit = 20,
  }) {
    final questions = getQuestionsForClass(classLevel);
    questions.shuffle();
    return questions.take(limit).toList();
  }

  static List<QuizQuestion> _buildSupplementaryQuestions({int? forClass}) {
    final classes = forClass == null ? [6, 7, 8, 9, 10] : [forClass];
    final subjects = <String>[
      'Science',
      'Mathematics',
      'Social Science',
      'English',
      'Kannada',
    ];
    final all = <QuizQuestion>[];

    for (final classLevel in classes) {
      for (final subject in subjects) {
        for (var index = 0; index < 20; index++) {
          final topic = _topicFor(subject, index);
          final options = <String>[
            topic,
            '${topic} review',
            '${topic} practice',
            '${topic} revision',
          ];
          final answer = options[(index + 1) % 4];
          all.add(
            QuizQuestion(
              question:
                  'Class $classLevel $subject practice question ${index + 1}: Which option best describes $topic?',
              options: options,
              answer: answer,
              explanation:
                  'This supplementary practice item reinforces the $subject topic of $topic for Class $classLevel.',
              classLevel: classLevel,
              subject: subject,
              chapter: 'Revision Practice',
              difficulty: index % 2 == 0 ? 'Easy' : 'Medium',
            ),
          );
        }
      }
    }

    return all;
  }

  static String _topicFor(String subject, int index) {
    final map = {
      'Science': [
        'cell structure',
        'light',
        'energy',
        'matter',
        'plant growth',
        'forces',
        'sound',
        'nutrition',
        'weather',
        'ecosystem',
      ],
      'Mathematics': [
        'fractions',
        'geometry',
        'decimals',
        'integers',
        'algebra',
        'ratios',
        'area',
        'perimeter',
        'statistics',
        'probability',
      ],
      'Social Science': [
        'civics',
        'geography',
        'history',
        'economics',
        'culture',
        'resources',
        'democracy',
        'transport',
        'population',
        'government',
      ],
      'English': [
        'grammar',
        'vocabulary',
        'reading',
        'writing',
        'comprehension',
        'tenses',
        'articles',
        'spelling',
        'punctuation',
        'pronouns',
      ],
      'Kannada': [
        'ವ್ಯಾಕರಣ',
        'ಪದಗಳು',
        'ಅರ್ಥ',
        'ವಾಕ್ಯರಚನೆ',
        'ಅಕ್ಷರ',
        'ಸಾಹಿತ್ಯ',
        'ಶಬ್ದ',
        'ಗದ್ಯ',
        'ಕಾವ್ಯ',
        'ಸಂಸ್ಕೃತಿ',
      ],
    };
    final topics = map[subject] ?? ['revision'];
    return topics[index % topics.length];
  }
}
