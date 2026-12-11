import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/theme_notifier.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.surface.withValues(alpha: 0.95),
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (AuthService.instance.currentUser case final user?)
                  _InfoCard(
                    title: user.name,
                    body: '${user.email}\n${user.grade}',
                    action: TextButton.icon(
                      onPressed: () => AuthService.instance.logout(),
                      icon: const Icon(Icons.logout),
                      label: const Text('Log out'),
                    ),
                  ),
                if (AuthService.instance.currentUser != null)
                  const SizedBox(height: 14),
                _InfoCard(
                  title: 'KAEdu AI Tutor',
                  body:
                      'Ask questions about your studies and get personalized, curriculum-grounded explanations.',
                ),
                const SizedBox(height: 14),
                _InfoCard(
                  title: 'Privacy',
                  body:
                      'AI responses are securely processed through the KAEdu backend.',
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Theme',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text('Choose the look that feels best for you.'),
                        const SizedBox(height: 12),
                        _ThemeSelector(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String body;
  final Widget? action;

  const _InfoCard({required this.title, required this.body, this.action});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (action != null) action!,
            const SizedBox(height: 8),
            Text(
              body,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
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
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _ThemeChip(
          label: 'System',
          selected: _mode == ThemeMode.system,
          onTap: () => _setMode(ThemeMode.system),
        ),
        _ThemeChip(
          label: 'Light',
          selected: _mode == ThemeMode.light,
          onTap: () => _setMode(ThemeMode.light),
        ),
        _ThemeChip(
          label: 'Dark',
          selected: _mode == ThemeMode.dark,
          onTap: () => _setMode(ThemeMode.dark),
        ),
      ],
    );
  }
}

class _ThemeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
