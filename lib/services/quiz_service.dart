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

  static final Set<String> _stopwords = {
    'the',
    'and',
    'for',
    'with',
    'from',
    'that',
    'this',
    'which',
    'into',
    'between',
    'their',
    'there',
    'were',
    'have',
    'has',
    'are',
    'is',
    'a',
    'an',
    'of',
    'in',
    'on',
    'to',
    'by',
    'as',
    'be',
    'or',
  };

  /// Extract candidate keywords from a chapter content. We prefer multi-word
  /// capitalized phrases (proper nouns) and then high-frequency longer words.
  static List<String> _extractKeywords(String text, {int max = 6}) {
    if (text.trim().isEmpty) return [];
    final caps = <String>{};
    final capReg = RegExp(r"\b([A-Z][a-z]{2,}(?:\s+[A-Z][a-z]{2,})*)\b");
    for (final m in capReg.allMatches(text)) {
      final s = m.group(0)!.trim();
      if (s.split(RegExp(r'\s+')).length <= 4) caps.add(s);
    }

    // word frequency fallback
    final cleaned = text
        .replaceAll(RegExp(r"[^A-Za-z0-9\s]"), ' ')
        .toLowerCase();
    final freq = <String, int>{};
    for (final w in cleaned.split(RegExp(r'\s+'))) {
      if (w.length <= 3) continue;
      if (_stopwords.contains(w)) continue;
      freq[w] = (freq[w] ?? 0) + 1;
    }
    final frequent = freq.keys.toList()
      ..sort((a, b) => freq[b]!.compareTo(freq[a]!));

    final result = <String>[];
    result.addAll(caps);
    for (final w in frequent) {
      if (result.length >= max) break;
      if (!result.contains(w)) result.add(w);
    }
    return result.take(max).toList();
  }

  static String _makeFalseVariant(String sentence) {
    // simple heuristic: if sentence contains ' is ', flip to ' is not '
    if (sentence.contains(' is '))
      return sentence.replaceFirst(' is ', ' is not ');
    if (sentence.contains(' are '))
      return sentence.replaceFirst(' are ', ' are not ');
    // swap a number if present
    final numReg = RegExp(r'\b(\d+)\b');
    final m = numReg.firstMatch(sentence);
    if (m != null) {
      final n = int.tryParse(m.group(1)!) ?? 0;
      return sentence.replaceFirst(m.group(0)!, (n + 1).toString());
    }
    // fallback: append an incorrect clause
    return sentence + ' (this statement is incorrect)';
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

      // Try to extract keywords for better question types
      final keywords = _extractKeywords(content, max: 6);

      // Decide question type: prefer fill-in-the-blank, then true/false, then title-MCQ
      final typeRoll = _rnd.nextInt(100);

      if (keywords.isNotEmpty && typeRoll < 60) {
        // Fill-in-the-blank: pick a sentence containing a keyword
        final sentences = content.split(RegExp(r'[\.।!?]\s+'));
        String? chosen;
        String? key;
        for (final s in sentences) {
          for (final k in keywords) {
            if (s.toLowerCase().contains(k.toLowerCase())) {
              chosen = s.trim();
              key = k;
              break;
            }
          }
          if (chosen != null) break;
        }

        if (chosen != null && key != null) {
          final blank = chosen.replaceAllMapped(
            RegExp(RegExp.escape(key), caseSensitive: false),
            (m) => '_____',
          );
          // distractor words from other chapter keywords
          final pool = <String>[];
          for (final a in allChapters) {
            final kw = _extractKeywords(a['content'] ?? '', max: 4);
            pool.addAll(kw);
          }
          pool.removeWhere((p) => p.toLowerCase() == key!.toLowerCase());
          final distract = <String>{};
          pool.shuffle(_rnd);
          for (final p in pool) {
            if (distract.length >= 3) break;
            if (!_isTooSimilar(p, key) && p.length > 2) distract.add(p);
          }
          for (final g in _genericDistractors) {
            if (distract.length >= 3) break;
            if (!_isTooSimilar(g, key)) distract.add(g);
          }
          final options = <String>[key, ...distract.toList()];
          options.shuffle(_rnd);
          final answer = options.indexOf(key);
          final qText = blank.length > 10
              ? (blank.length > 160 ? blank.substring(0, 160) + '...' : blank)
              : (summary.isNotEmpty ? summary : 'Fill the blank:');
          questions.add({'q': qText, 'options': options, 'answer': answer});
          continue;
        }
      }

      if (summary.isNotEmpty && typeRoll >= 60 && typeRoll < 85) {
        // True/False: use summary as true option, make a simple false variant
        final trueStmt = summary.length > 180
            ? summary.substring(0, 180) + '...'
            : summary;
        final falseStmt = _makeFalseVariant(trueStmt);
        final opts = <String>[trueStmt, falseStmt]..shuffle(_rnd);
        final answer = opts.indexOf(trueStmt);
        final qText = 'Which statement about this chapter is correct?';
        questions.add({'q': qText, 'options': opts, 'answer': answer});
        continue;
      }

      // Fallback: title-based MCQ (previous behavior)
      final candidates = <String>[];
      for (final a in allChapters) {
        final t = a['title'] ?? '';
        if (t.isEmpty) continue;
        if (t == title) continue;
        if (a['subject'] == subject)
          candidates.insert(0, t);
        else
          candidates.add(t);
      }
      final distractors = <String>[];
      for (final c in candidates) {
        if (distractors.length >= 3) break;
        if (_isTooSimilar(c, title)) continue;
        if (!distractors.contains(c)) distractors.add(c);
      }
      for (final g in _genericDistractors) {
        if (distractors.length >= 3) break;
        if (!_isTooSimilar(g, title) && !distractors.contains(g))
          distractors.add(g);
      }
      final options = <String>[title, ...distractors];
      if (options.length < 2)
        options.addAll(
          _genericDistractors
              .where((d) => !_isTooSimilar(d, title))
              .take(2 - options.length),
        );
      options.shuffle(_rnd);
      final answer = options.indexOf(title);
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
