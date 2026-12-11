import 'package:flutter_test/flutter_test.dart';
import 'package:karnataka_syllabus_app/services/question_bank_service.dart';

void main() {
  test('question bank contains at least 500 curated MCQs', () {
    final questions = QuestionBankService.getAllQuestions();
    expect(questions.length, greaterThanOrEqualTo(500));
  });

  test('every question has exactly four options and a valid answer', () {
    final questions = QuestionBankService.getAllQuestions();
    for (final question in questions) {
      expect(question.options.length, 4);
      expect(question.options.contains(question.answer), isTrue);
      expect(question.explanation.trim().isNotEmpty, isTrue);
    }
  });
}
