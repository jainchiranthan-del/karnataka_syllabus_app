import 'package:flutter/material.dart';
import 'package:karnataka_syllabus_app/screens/subject_screen.dart';

class GradeScreen extends StatelessWidget {
  final String grade;
  const GradeScreen({super.key, required this.grade});

  @override
  Widget build(BuildContext context) {
    final subjects = <String>[
      'Mathematics',
      'Science',
      'English',
      'Kannada',
      'Social Science',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(grade),
        backgroundColor: Colors.blue,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: subjects.length,
        itemBuilder: (context, index) {
          final subject = subjects[index];
          return Card(
            child: ListTile(
              title: Text(subject),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SubjectScreen(grade: grade, subject: subject),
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