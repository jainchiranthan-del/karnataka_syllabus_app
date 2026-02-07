import '../data/syllabus_data.dart' as syllabus;

/// Local-only chat service — answers come from the packaged `syllabus` data
/// and friendly small-talk responses.
class ChatService {
  Future<String> sendMessage(String message) async {
    // Local-only: immediate synchronous logic wrapped in a Future for API
    // consistency with earlier async implementations.
    return Future.value(_localAnswer(message));
  }

  String _localAnswer(String message) {
    final m = message.toLowerCase().trim();

    // Basic conversational intents (small talk) handled locally.
    final greetings = ['hi', 'hello', 'hey', 'namaste', 'hai'];
    for (final g in greetings) {
      if (m == g || m.startsWith('$g ') || m.contains(' $g ')) {
        return 'Hello! I can help with the Karnataka syllabus, textbooks and chapters. Ask me for a grade, subject or a topic.';
      }
    }
    if (m.contains('how are you') ||
        m.contains('how r you') ||
        m.contains('how are u')) {
      return 'I\'m just code, but I\'m ready to help! Ask me about grades, subjects or textbooks.';
    }
    if (m.contains('thank') ||
        m.contains('thanks') ||
        m.contains('thank you')) {
      return 'You\'re welcome — happy to help!';
    }
    if (m.contains('who are you') || m.contains('what are you')) {
      return 'I\'m a small assistant bundled with this app. I can show which textbooks and chapters match your query.';
    }

    // If the user asks to explain a topic, try to find the best matching
    // chapter and return its short content plus where to find the textbook.
    final explainPrefixes = [
      'what is',
      'explain',
      'tell me about',
      'describe',
      'define',
      'who is',
    ];
    for (final p in explainPrefixes) {
      if (m.startsWith(p)) {
        final topic = message.substring(p.length).trim().toLowerCase();
        if (topic.isNotEmpty) {
          // search for the best matching chapter
          final results = <Map<String, String>>[];
          for (final gradeEntry in syllabus.syllabus.entries) {
            final grade = gradeEntry.key;
            for (final subjectEntry in gradeEntry.value.entries) {
              final subject = subjectEntry.key;
              for (final chapter in subjectEntry.value) {
                final title = (chapter['title'] ?? '').toLowerCase();
                final content = (chapter['content'] ?? '').toLowerCase();
                if (title.contains(topic) ||
                    content.contains(topic) ||
                    subject.toLowerCase().contains(topic)) {
                  final found = Map<String, String>.from(chapter);
                  found['grade'] = grade;
                  found['subject'] = subject;
                  results.add(found);
                }
              }
            }
          }
          if (results.isNotEmpty) {
            final first = results.first;
            final title = first['title'] ?? 'Unknown';
            final short = first['content'] ?? '';
            final asset = first['textbookAsset'] ?? '';
            final grade = first['grade'] ?? '';
            final subject = first['subject'] ?? '';
            final buffer = StringBuffer();
            buffer.writeln('$title — $grade / $subject');
            if (short.isNotEmpty) buffer.writeln('\nSummary: $short');
            if (asset.isNotEmpty)
              buffer.writeln('\nYou can open the textbook here: $asset');
            buffer.writeln(
              '\nIf you want more, ask for the chapter or "open textbook" to view the PDF.',
            );
            return buffer.toString();
          }
        }
        break;
      }
    }

    // Better fuzzy-ish scoring search over tokens. Tokenize the query and
    // score chapters by how many tokens match title/content/subject. Titles
    // get higher weight than content.
    List<String> _tokens(String s) {
      final cleaned = s.replaceAll(RegExp(r"[^a-z0-9 ]"), ' ');
      return cleaned
          .split(RegExp(r"\s+"))
          .map((t) => t.trim())
          .where((t) => t.length > 1)
          .toList();
    }

    final qTokens = _tokens(m);
    final scored = <Map<String, dynamic>>[]; // {score, grade, subject, chapter}
    for (final gradeEntry in syllabus.syllabus.entries) {
      final grade = gradeEntry.key;
      for (final subjectEntry in gradeEntry.value.entries) {
        final subject = subjectEntry.key;
        final subjectLc = subject.toLowerCase();
        for (final chapter in subjectEntry.value) {
          final title = (chapter['title'] ?? '').toLowerCase();
          final content = (chapter['content'] ?? '').toLowerCase();
          var score = 0;
          for (final tkn in qTokens) {
            if (title.contains(tkn)) score += 3;
            if (subjectLc.contains(tkn)) score += 2;
            if (content.contains(tkn)) score += 1;
          }
          // Extra bump if full query is substring of title/content
          if (m.isNotEmpty && title.contains(m)) score += 4;
          if (m.isNotEmpty && content.contains(m)) score += 2;
          if (score > 0) {
            scored.add({
              'score': score,
              'grade': grade,
              'subject': subject,
              'chapter': chapter,
            });
          }
        }
      }
    }

    if (scored.isEmpty) {
      return 'No matching syllabus entries found locally. Try asking about a grade, subject, or a chapter title.';
    }

    scored.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    // If the user asked an explain-style question, return the top match as a
    // short summary. Otherwise list the top few matches to guide the user.
    final top = scored.first;
    final topChapter = Map<String, String>.from(top['chapter'] as Map);
    final title = topChapter['title'] ?? 'Unknown';
    final short = topChapter['content'] ?? '';
    final asset = topChapter['textbookAsset'] ?? '';
    final grade = top['grade'] as String;
    final subject = top['subject'] as String;

    // If the query looks like a direct question (was handled above for
    // 'explain' prefixes), we'll still provide a summary here for any strong
    // match.
    if (qTokens.length >= 1) {
      final buffer = StringBuffer();
      buffer.writeln('$title — $grade / $subject');
      if (short.isNotEmpty) buffer.writeln('\nSummary: $short');
      if (asset.isNotEmpty)
        buffer.writeln('\nYou can open the textbook here: $asset');
      buffer.writeln('\nOther high-ranked matches:');
      final others = scored.skip(1).take(4).toList();
      for (final o in others) {
        final c = Map<String, String>.from(o['chapter'] as Map);
        buffer.writeln('- ${o['grade']} / ${o['subject']} / ${c['title']}');
      }
      buffer.writeln(
        '\nIf you want the full chapter, ask "open textbook" after selecting a match.',
      );
      return buffer.toString();
    }
    return 'Found matches but couldn\'t craft a reply. Try a more specific phrase.';
  }
}
