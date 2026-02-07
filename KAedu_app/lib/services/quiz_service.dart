import 'dart:math';
import '../data/syllabus_data.dart' as syllabus;

class QuizService {
  static final Random _rnd = Random();

  static final List<String> _genericDistractors = [
    'General Science',
    'Mathematics',
    'History',
    'Geography',
    'Civics',
    'Environment',
  ];

  static String _firstSentence(String text) {
    final t = text.replaceAll('\n', ' ').trim();
    if (t.isEmpty) return '';
    final parts = t.split(RegExp(r'[\.।!?]\s+'));
    for (final p in parts) {
      final s = p.trim();
      if (s.length >= 20) return s;
    }
    return t.length <= 160 ? t : t.substring(0, 160) + '...';
  }

  static String _normalize(String s) => s.toLowerCase().trim();

  static bool _isTooSimilar(String a, String b) {
    final sa = _normalize(a).split(RegExp(r'\s+')).toSet();
    final sb = _normalize(b).split(RegExp(r'\s+')).toSet();
    if (sa.isEmpty || sb.isEmpty) return false;
    final common = sa.intersection(sb).length;
    final longer = max(sa.length, sb.length);
    return longer > 0 && (common / longer) > 0.5;
  }

  /// Generate a more meaningful multiple-choice quiz for [grade] and [subject].
  /// Uses chapter summaries (first sentence) as prompts and picks plausible
  /// distractors from other chapter titles, preferring same-subject chapters.
  static Map<String, dynamic> generateQuiz({
    required String grade,
    required String subject,
    int numQuestions = 5,
    int timeSeconds = 180,
  }) {
    final chapters = (syllabus.syllabus[grade]?[subject] ?? [])
        .cast<Map<String, String>>();

    // flatten all chapters with metadata
    final allChapters = <Map<String, String>>[];
    for (final g in syllabus.syllabus.entries) {
      for (final s in g.value.entries) {
        for (final c in s.value) {
          final m = Map<String, String>.from(c);
          m['grade'] = g.key;
          m['subject'] = s.key;
          allChapters.add(m);
        }
      }
    }

    if (chapters.isEmpty) {
      // fallback: simple subject question
      return {
        'id': 'gen_${grade}_$subject',
        'title': '$grade - $subject (generated)',
        'grade': grade,
        'subject': subject,
        'timeSeconds': timeSeconds,
        'questions': [
          {
            'q': 'This quiz is about which subject?',
            'options': [subject, ..._genericDistractors.take(3)],
            'answer': 0,
          },
        ],
      };
    }

    // sample chapters without replacement
    final indices = List<int>.generate(chapters.length, (i) => i)
      ..shuffle(_rnd);
    final pickCount = min(numQuestions, indices.length);
    final pick = indices.take(pickCount).map((i) => chapters[i]).toList();

    final questions = <Map<String, dynamic>>[];
    for (final ch in pick) {
      final title = ch['title'] ?? 'Chapter';
      final content = ch['content'] ?? '';
      final summary = _firstSentence(content);

      // Build distractor pool: prefer same subject/grade, then others
      final candidates = <String>[];
      for (final a in allChapters) {
        final t = a['title'] ?? '';
        if (t.isEmpty) continue;
        if (t == title) continue;
        // prefer same subject first
        if (a['subject'] == subject)
          candidates.insert(0, t);
        else
          candidates.add(t);
      }

      // pick up to 3 distractors that are not too similar
      final distractors = <String>[];
      for (final c in candidates) {
        if (distractors.length >= 3) break;
        if (_isTooSimilar(c, title)) continue;
        if (!distractors.contains(c)) distractors.add(c);
      }

      // if insufficient distractors, add generic ones
      for (final g in _genericDistractors) {
        if (distractors.length >= 3) break;
        if (!_isTooSimilar(g, title) && !distractors.contains(g))
          distractors.add(g);
      }

      final options = <String>[title, ...distractors];
      // ensure we have at least 2 options
      if (options.length < 2)
        options.addAll(
          _genericDistractors
              .where((d) => !_isTooSimilar(d, title))
              .take(2 - options.length),
        );
      options.shuffle(_rnd);
      final answer = options.indexOf(title);

      // build a clear prompt: use summary if good, otherwise a subject contextual prompt
      final qText = summary.isNotEmpty
          ? (summary.length > 140 ? summary.substring(0, 140) + '...' : summary)
          : 'Which chapter title best matches the topic of this chapter in $grade $subject?';

      questions.add({'q': qText, 'options': options, 'answer': answer});
    }

    return {
      'id': 'gen_${grade}_$subject',
      'title': '$grade - $subject (generated)',
      'grade': grade,
      'subject': subject,
      'timeSeconds': timeSeconds,
      'questions': questions,
    };
  }
}
