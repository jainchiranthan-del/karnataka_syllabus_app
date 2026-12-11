import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quiz_question.dart';
import '../data/question_concept_mapping.dart';
import '../models/performance_attempt.dart';
import '../services/question_bank_service.dart';
import '../services/performance_repository.dart';

class QuizScreen extends StatefulWidget {
  final String? quizId;
  final Map<String, dynamic>? quizMap;
  final List<QuizQuestion>? questions;
  final String? title;
  final int? classLevel;
  final int? timeSeconds;

  const QuizScreen({
    super.key,
    this.quizId,
    this.quizMap,
    this.questions,
    this.title,
    this.classLevel,
    this.timeSeconds,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<QuizQuestion> questions;
  late final String title;
  late final int timeSeconds;
  int _index = 0;
  int _score = 0;
  bool _answered = false;
  int _selected = -1;
  Timer? _timer;
  int _remaining = 0;
  final PerformanceRepository _performanceRepository = PerformanceRepository();
  late final String _quizSessionId;

  @override
  void initState() {
    super.initState();
    questions = widget.questions ?? _buildQuestions();
    title = widget.title ?? 'Karnataka Quiz Practice';
    timeSeconds = widget.timeSeconds ?? 0;
    _remaining = timeSeconds;
    _quizSessionId = 'quiz_${DateTime.now().microsecondsSinceEpoch}';
    _startTimer();
  }

  List<QuizQuestion> _buildQuestions() {
    if (widget.quizMap != null) {
      final legacyQuestions =
          (widget.quizMap!['questions'] as List?) ?? const [];
      return legacyQuestions.map((item) {
        final q = item as Map<String, dynamic>;
        return QuizQuestion(
          question: q['q'] as String,
          options: List<String>.from(q['options'] as List),
          answer: (q['options'] as List)[q['answer'] as int] as String,
          explanation: 'Review the topic carefully and try again next time.',
          classLevel: 6,
          subject: widget.quizMap!['subject'] as String? ?? 'General',
          chapter: 'Mixed Practice',
          difficulty: 'Medium',
        );
      }).toList();
    }

    if (widget.classLevel != null) {
      return QuestionBankService.getRandomQuestions(
        classLevel: widget.classLevel!,
        limit: 20,
      );
    }

    return const [];
  }

  void _startTimer() {
    _timer?.cancel();
    if (_remaining <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() {
        _remaining -= 1;
        if (_remaining <= 0) {
          _finish();
        }
      });
    });
  }

  void _select(int idx) {
    if (_answered) return;
    final question = questions[_index];
    final isCorrect = question.options[idx] == question.answer;
    setState(() {
      _answered = true;
      _selected = idx;
      if (isCorrect) _score += 1;
    });
    unawaited(_recordAttempt(question, idx, isCorrect));
  }

  Future<void> _recordAttempt(
    QuizQuestion question,
    int selectedIndex,
    bool isCorrect,
  ) async {
    final concept = conceptForQuestion(question);
    if (concept == null) return;
    final timestamp = DateTime.now();
    await _performanceRepository.saveAttempt(
      PerformanceAttempt(
        attemptId: '${_quizSessionId}_${question.id}',
        questionId: question.id,
        grade: concept.grade,
        subject: concept.subject,
        chapter: concept.chapter,
        conceptId: concept.conceptId,
        difficulty: concept.difficulty,
        selectedAnswer: question.options[selectedIndex],
        correctAnswer: question.answer,
        isCorrect: isCorrect,
        score: isCorrect ? 1 : 0,
        maximumScore: 1,
        timestamp: timestamp,
        quizSessionId: _quizSessionId,
        misconceptionTag: misconceptionTagFor(
          question.id,
          question.options[selectedIndex],
        ),
      ),
    );
  }

  void _nextQuestion() {
    if (_index + 1 >= questions.length) {
      _finish();
      return;
    }
    setState(() {
      _index += 1;
      _answered = false;
      _selected = -1;
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final total = questions.length;
    final percent = total == 0 ? 0 : ((_score / total) * 100).round();
    try {
      final prefs = await SharedPreferences.getInstance();
      final key =
          'best_${widget.quizId ?? title.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}';
      final prev = prefs.getInt(key) ?? -1;
      if (percent > prev) await prefs.setInt(key, percent);
    } catch (_) {}

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Quiz complete'),
        content: Text('Score: $_score / $total\nPercent: $percent%'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop(percent);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('No questions available.')),
      );
    }

    if (_index >= questions.length) {
      return const Scaffold(body: Center(child: Text('Finishing...')));
    }

    final q = questions[_index];
    final opts = q.options;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (_remaining > 0)
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Text('Time: $_remaining s'),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Question ${_index + 1} of ${questions.length}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(q.question, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 18),
            ...List.generate(opts.length, (i) {
              final isCorrect = opts[i] == q.answer;
              final isSelected = _selected == i;
              Color? bg;
              if (_answered) {
                if (isCorrect) {
                  bg = Colors.green.shade600;
                } else if (isSelected) {
                  bg = Colors.red.shade600;
                }
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        bg ?? Theme.of(context).colorScheme.primary,
                    foregroundColor: () {
                      final Color c =
                          bg ?? Theme.of(context).colorScheme.primary;
                      final Brightness b = ThemeData.estimateBrightnessForColor(
                        c,
                      );
                      return b == Brightness.dark ? Colors.white : Colors.black;
                    }(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => _select(i),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(opts[i], style: const TextStyle(fontSize: 16)),
                  ),
                ),
              );
            }),
            if (_answered) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _selected != -1 && _selected != opts.indexOf(q.answer)
                      ? 'Correct answer: ${q.answer}\n${q.explanation}'
                      : q.explanation,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _nextQuestion,
                child: Text(
                  _index + 1 >= questions.length
                      ? 'Finish Quiz'
                      : 'Next Question',
                ),
              ),
            ],
            const Spacer(),
            Text('Score: $_score', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _finish,
              child: const Text('Finish Quiz'),
            ),
          ],
        ),
      ),
    );
  }
}
