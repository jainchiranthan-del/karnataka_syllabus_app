import 'package:flutter/material.dart';
import 'package:karnataka_syllabus_app/screens/grade_screen.dart';
import 'package:karnataka_syllabus_app/screens/chat_screen.dart';
import 'package:karnataka_syllabus_app/screens/settings_screen.dart';
import 'package:karnataka_syllabus_app/screens/quiz_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Karnataka Syllabus App'),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select Grade:',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _buildGradeButton(context, '6th Grade'),
            _buildGradeButton(context, '7th Grade'),
            _buildGradeButton(context, '8th Grade'),
            _buildGradeButton(context, '9th Grade'),
            _buildGradeButton(context, '10th Grade'),
            const SizedBox(height: 12),
            _buildChatButton(context),
            const SizedBox(height: 8),
            _buildQuizButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildGradeButton(BuildContext context, String grade) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade600,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => GradeScreen(grade: grade)),
          );
        },
        child: Text(
          grade,
          style: const TextStyle(fontSize: 18, color: Colors.white),
        ),
      ),
    );
  }

  // All PDFs list removed per user request.

  Widget _buildChatButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: OutlinedButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ChatScreen()),
          );
        },
        child: const Text('Chat with Assistant'),
      ),
    );
  }

  Widget _buildQuizButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: OutlinedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const QuizListScreen()),
          );
        },
        icon: const Icon(Icons.quiz),
        label: const Text('Quizzes'),
      ),
    );
  }
}
