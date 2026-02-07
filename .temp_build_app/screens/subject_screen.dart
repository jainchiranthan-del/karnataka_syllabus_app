import 'package:flutter/material.dart';
import 'package:karnataka_syllabus_app/screens/lesson_detail_screen.dart';
import 'lesson_screen.dart';
import '../data/syllabus_data.dart';

class SubjectScreen extends StatelessWidget {
  final String grade;
  final String subject;

  const SubjectScreen({super.key, required this.grade, required this.subject});

  @override
  Widget build(BuildContext context) {
    final chapters = syllabus[grade]?[subject] ?? <Map<String, String>>[];

    return Scaffold(
      appBar: AppBar(
        title: Text('$subject - $grade'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Chapters: ${chapters.length}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: chapters.length,
                itemBuilder: (context, index) {
                  final item = chapters[index];
                  final title = item['title'] ?? 'Chapter ${index + 1}';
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
                              chapterContent: item['content'] ?? '',
                              textbookAsset: item['textbookAsset'] ?? '',
                              textbookLink: item['textbookLink'] ?? '',
                              youtubeLink: item['youtubeLink'] ?? '',
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        LessonScreen(grade: grade, subject: subject),
                  ),
                );
              },
              child: const Text('Open Lessons'),
            ),
          ],
        ),
      ),
    );
  }
}
