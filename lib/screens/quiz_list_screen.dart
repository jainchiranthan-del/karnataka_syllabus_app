import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/quizzes.dart';
import '../data/generated_quizzes.dart' as gen;
import 'quiz_screen.dart';
import '../services/quiz_service.dart';
import '../data/syllabus_data.dart' as syllabus;

class QuizListScreen extends StatefulWidget {
  const QuizListScreen({Key? key}) : super(key: key);

  @override
  State<QuizListScreen> createState() => _QuizListScreenState();
}

class _QuizListScreenState extends State<QuizListScreen> {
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
      for (final key in quizzes.keys) {
        final v = prefs.getInt('best_${key}') ?? -1;
        if (v >= 0) map[key] = v;
      }
      for (final key in gen.generatedQuizzes.keys) {
        final v = prefs.getInt('best_${key}') ?? -1;
        if (v >= 0) map[key] = v;
      }
      if (mounted) setState(() => _bestScores = map);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final generatedWidgets = <Widget>[];
    for (final gradeEntry in syllabus.syllabus.entries) {
      final grade = gradeEntry.key;
      for (final subjectEntry in gradeEntry.value.entries) {
        final subject = subjectEntry.key;
        generatedWidgets.add(
          Card(
            child: ListTile(
              title: Text('$grade · $subject'),
              subtitle: const Text('Generate a quick quiz from chapters'),
              trailing: ElevatedButton(
                child: const Text('Generate'),
                onPressed: () async {
                  final gen = QuizService.generateQuiz(
                    grade: grade,
                    subject: subject,
                    numQuestions: 5,
                    timeSeconds: 180,
                  );
                  final res = await Navigator.push<int?>(
                    context,
                    MaterialPageRoute(builder: (_) => QuizScreen(quizMap: gen)),
                  );
                  if (res != null) await _loadScores();
                },
              ),
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Quizzes')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // static quizzes
          ...quizzes.entries.map((e) {
            final q = e.value;
            final best = _bestScores[e.key] ?? -1;
            return Card(
              child: ListTile(
                title: Text(q['title'] as String),
                subtitle: Text(
                  '${q['grade']} · ${q['subject']}' +
                      (best >= 0 ? ' · Best: $best' : ''),
                ),
                trailing: ElevatedButton(
                  child: const Text('Start'),
                  onPressed: () async {
                    final res = await Navigator.push<int?>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QuizScreen(quizId: e.key),
                      ),
                    );
                    if (res != null) await _loadScores();
                  },
                ),
              ),
            );
          }),

          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'Generate quizzes from syllabus',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),

          // generated quizzes per grade/subject
          ...generatedWidgets,

          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'Generated quizzes (from textbooks)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),

          // list quizzes generated from PDFs
          ...gen.generatedQuizzes.entries.map((e) {
            final q = e.value as Map<String, dynamic>;
            final best = _bestScores[e.key] ?? -1;
            return Card(
              child: ListTile(
                title: Text(q['title'] as String),
                subtitle: Text(
                  '${q['grade']} · ${q['subject']}' +
                      (best >= 0 ? ' · Best: $best' : ''),
                ),
                trailing: ElevatedButton(
                  child: const Text('Start'),
                  onPressed: () async {
                    final res = await Navigator.push<int?>(
                      context,
                      MaterialPageRoute(builder: (_) => QuizScreen(quizMap: q)),
                    );
                    if (res != null) await _loadScores();
                  },
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
