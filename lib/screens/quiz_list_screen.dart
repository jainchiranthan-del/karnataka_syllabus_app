import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/question_bank_service.dart';
import 'quiz_screen.dart';

class QuizListScreen extends StatefulWidget {
  const QuizListScreen({super.key});

  @override
  State<QuizListScreen> createState() => _QuizListScreenState();
}

class _QuizListScreenState extends State<QuizListScreen> {
  final List<_QuizOption> _options = [
    _QuizOption(
      classLevel: 6,
      title: 'Class 6 Practice',
      subtitle: 'Science, Maths, English, Kannada and Social Science',
    ),
    _QuizOption(
      classLevel: 7,
      title: 'Class 7 Practice',
      subtitle: 'Concept-rich MCQs with mixed subjects',
    ),
    _QuizOption(
      classLevel: 8,
      title: 'Class 8 Practice',
      subtitle: 'Higher-level questions with explanations',
    ),
    _QuizOption(
      classLevel: 9,
      title: 'Class 9 Practice',
      subtitle: 'Board-style revision questions',
    ),
    _QuizOption(
      classLevel: 10,
      title: 'Class 10 Practice',
      subtitle: 'Comprehensive exam readiness practice',
    ),
  ];

  Map<String, int> _bestScores = {};

  @override
  void initState() {
    super.initState();
    _loadScores();
  }

  Future<void> _loadScores() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, int> map = {};
      for (final option in _options) {
        final key = 'best_${option.classLevel}';
        final v = prefs.getInt(key) ?? -1;
        if (v >= 0) map[key] = v;
      }
      if (mounted) setState(() => _bestScores = map);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Karnataka Quiz Bank')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '500+ curated MCQs',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Practice fresh, syllabus-aligned questions for Classes 6 to 10 with explanations and instant feedback.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      final res = await Navigator.push<int?>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizScreen(
                            title: 'Mixed Practice',
                            questions: QuestionBankService.getRandomQuestions(
                              classLevel: 6,
                              limit: 20,
                            ),
                          ),
                        ),
                      );
                      if (res != null) await _loadScores();
                    },
                    icon: const Icon(Icons.quiz_outlined),
                    label: const Text('Start mixed practice'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Choose a class',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._options.map((option) {
            final best = _bestScores['best_${option.classLevel}'] ?? -1;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(option.title),
                subtitle: Text(
                  '${option.subtitle}${best >= 0 ? ' · Best: $best%' : ''}',
                ),
                trailing: ElevatedButton(
                  onPressed: () async {
                    final res = await Navigator.push<int?>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QuizScreen(
                          title: option.title,
                          classLevel: option.classLevel,
                          timeSeconds: 600,
                        ),
                      ),
                    );
                    if (res != null) await _loadScores();
                  },
                  child: const Text('Start'),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _QuizOption {
  final int classLevel;
  final String title;
  final String subtitle;

  const _QuizOption({
    required this.classLevel,
    required this.title,
    required this.subtitle,
  });
}
