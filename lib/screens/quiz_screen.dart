import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/quizzes.dart';

class QuizScreen extends StatefulWidget {
  final String? quizId;
  final Map<String, dynamic>? quizMap;
  const QuizScreen({super.key, this.quizId, this.quizMap});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final Map<String, dynamic> quiz;
  int _index = 0;
  int _score = 0;
  bool _answered = false;
  int _selected = -1;
  Timer? _timer;
  int _remaining = 0;

  @override
  void initState() {
    super.initState();
    if (widget.quizMap != null) {
      quiz = widget.quizMap!;
    } else if (widget.quizId != null) {
      quiz = quizzes[widget.quizId!]!;
    } else {
      quiz = {
        'id': 'empty',
        'title': 'Empty Quiz',
        'timeSeconds': 0,
        'questions': [],
      };
    }
    _remaining = quiz['timeSeconds'] as int? ?? 0;
    _startTimer();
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
    setState(() {
      _answered = true;
      _selected = idx;
      final q = (quiz['questions'] as List)[_index] as Map<String, dynamic>;
      final correct = q['answer'] as int;
      if (idx == correct) _score += 1;
    });
    // move to next after short delay
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _index += 1;
        _answered = false;
        _selected = -1;
        if (_index >= (quiz['questions'] as List).length) {
          _finish();
        }
      });
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    final total = (quiz['questions'] as List).length;
    final percent = ((_score / total) * 100).round();
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'best_${quiz['id'] as String}';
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
    Navigator.of(context).pop(percent);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final questions = quiz['questions'] as List;
    if (_index >= questions.length) {
      return const Scaffold(body: Center(child: Text('Finishing...')));
    }
    final q = questions[_index] as Map<String, dynamic>;
    final opts = (q['options'] as List).cast<String>();

    return Scaffold(
      appBar: AppBar(
        title: Text(quiz['title'] as String),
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
            Text(q['q'] as String, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 18),
            ...List.generate(opts.length, (i) {
              final isCorrect = (q['answer'] as int) == i;
              final isSelected = _selected == i;
              Color? bg;
              if (_answered) {
                if (isCorrect)
                  bg = Colors.green.shade600;
                else if (isSelected)
                  bg = Colors.red.shade600;
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        bg ?? Theme.of(context).colorScheme.primary,
                    // choose readable foreground depending on background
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
            const Spacer(),
            Text('Score: $_score', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => _finish(),
              child: const Text('Finish Quiz'),
            ),
          ],
        ),
      ),
    );
  }
}
