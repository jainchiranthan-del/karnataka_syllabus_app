import 'package:flutter/material.dart';
import '../services/theme_notifier.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Local assistant',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'This app uses a local, built-in assistant that answers questions from the packaged Karnataka syllabus and has friendly conversation responses.',
            ),
            const SizedBox(height: 16),
            const Text('No external APIs are used.'),
            const SizedBox(height: 8),
            const Text(
              'If you want to add cloud AI later, that option can be re-enabled from here.',
            ),
            const Divider(height: 32),
            const Text('Theme', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _ThemeSelector(),
          ],
        ),
      ),
    );
  }
}

class _ThemeSelector extends StatefulWidget {
  @override
  State<_ThemeSelector> createState() => _ThemeSelectorState();
}

class _ThemeSelectorState extends State<_ThemeSelector> {
  ThemeMode _mode = ThemeNotifier.instance.mode;

  void _setMode(ThemeMode m) async {
    await ThemeNotifier.instance.setMode(m);
    setState(() => _mode = m);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        RadioListTile<ThemeMode>(
          value: ThemeMode.system,
          groupValue: _mode,
          title: const Text('System'),
          onChanged: (v) => _setMode(v ?? ThemeMode.system),
        ),
        RadioListTile<ThemeMode>(
          value: ThemeMode.light,
          groupValue: _mode,
          title: const Text('Light'),
          onChanged: (v) => _setMode(v ?? ThemeMode.light),
        ),
        RadioListTile<ThemeMode>(
          value: ThemeMode.dark,
          groupValue: _mode,
          title: const Text('Dark'),
          onChanged: (v) => _setMode(v ?? ThemeMode.dark),
        ),
      ],
    );
  }
}
