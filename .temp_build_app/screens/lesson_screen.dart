import 'package:flutter/material.dart';
import 'lesson_detail_screen.dart';
import '../data/syllabus_data.dart';

class LessonScreen extends StatelessWidget {
  final String grade;
  final String subject;
  const LessonScreen({super.key, required this.grade, required this.subject});

  @override
  Widget build(BuildContext context) {
    final chapters = syllabus[grade]?[subject] ?? <Map<String, String>>[];

    return Scaffold(
      appBar: AppBar(title: Text('$subject — $grade'), backgroundColor: Colors.blue),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: chapters.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final chapter = chapters[index];
          final title = chapter['title'] ?? 'Chapter ${index + 1}';
          return Card(
            child: ListTile(
              title: Text(title),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LessonDetailScreen(
                      grade: grade,
                      subject: subject,
                      chapterTitle: title,
                      chapterContent: chapter['content'] ?? '',
                      textbookAsset: chapter['textbookAsset'] ?? '',
                      textbookLink: chapter['textbookLink'] ?? '',
                      youtubeLink: chapter['youtubeLink'] ?? '',
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
