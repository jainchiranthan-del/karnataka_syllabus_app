import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:karnataka_syllabus_app/screens/grade_screen.dart';
import 'package:karnataka_syllabus_app/screens/chat_screen.dart';
import 'package:karnataka_syllabus_app/screens/settings_screen.dart';
import 'package:karnataka_syllabus_app/screens/quiz_list_screen.dart';
import 'package:karnataka_syllabus_app/models/concept_mastery.dart';
import 'package:karnataka_syllabus_app/models/learning_dna_profile.dart';
import 'package:karnataka_syllabus_app/services/learning_dna_service.dart';
import 'package:karnataka_syllabus_app/services/misconception_service.dart';
import 'package:karnataka_syllabus_app/models/misconception_evidence.dart';
import 'package:karnataka_syllabus_app/data/question_concept_mapping.dart';
import 'package:karnataka_syllabus_app/screens/subject_screen.dart';
import 'package:karnataka_syllabus_app/models/next_study_recommendation.dart';
import 'package:karnataka_syllabus_app/services/next_study_service.dart';
import 'package:karnataka_syllabus_app/screens/teach_back_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<_NavItem> _items = const [
    _NavItem(icon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.school_rounded, label: 'Grades'),
    _NavItem(icon: Icons.smart_toy_rounded, label: 'Assistant'),
    _NavItem(icon: Icons.quiz_rounded, label: 'Quiz'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFF2563EB),
      const Color(0xFF7C3AED),
      const Color(0xFFFF6B6B),
    ];

    final grades = [
      '6th Grade',
      '7th Grade',
      '8th Grade',
      '9th Grade',
      '10th Grade',
    ];

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KAEdu',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                Text(
                  'Study smarter',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x402563EB),
                blurRadius: 18,
                spreadRadius: 2,
                offset: Offset(0, 4),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const SettingsScreen()),
              );
            },
          ),
        ],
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
          child: Stack(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _buildContentPage(
                  key: ValueKey<int>(_selectedIndex),
                  context: context,
                  colors: colors,
                  grades: grades,
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: 0.62),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.26),
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(_items.length, (index) {
                          final item = _items[index];
                          final selected = index == _selectedIndex;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedIndex = index),
                              child: AnimatedScale(
                                scale: selected ? 1.08 : 1.0,
                                duration: const Duration(milliseconds: 220),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? Theme.of(context).colorScheme.primary
                                              .withValues(alpha: 0.16)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        child: Icon(
                                          item.icon,
                                          key: ValueKey(selected),
                                          color: selected
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                              : Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                          size: selected ? 24 : 22,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                              : Theme.of(
                                                  context,
                                                ).colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContentPage({
    required Key key,
    required BuildContext context,
    required List<Color> colors,
    required List<String> grades,
  }) {
    switch (_selectedIndex) {
      case 1:
        return _GradesPage(key: key, grades: grades, colors: colors);
      case 2:
        return _AssistantPage(key: key);
      case 3:
        return _QuizPage(key: key);
      case 0:
      default:
        return _HomeOverviewPage(key: key, colors: colors, grades: grades);
    }
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem({required this.icon, required this.label});
}

class _HomeOverviewPage extends StatelessWidget {
  final List<Color> colors;
  final List<String> grades;

  const _HomeOverviewPage({
    super.key,
    required this.colors,
    required this.grades,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 90, 18, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const QuizListScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(24),
              splashColor: Colors.white.withValues(alpha: 0.2),
              child: Ink(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.rocket_launch_rounded, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Start learning now',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Explore lessons, quizzes, and AI help in a calm and modern experience.',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white.withValues(alpha: 0.92),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [
                        _FeatureChip(label: 'Lessons'),
                        _FeatureChip(label: 'Quizzes'),
                        _FeatureChip(label: 'Assistant'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _LearningDnaSection(),
          const _MisconceptionSection(),
          const _NextStudySection(),
          const _TeachBackEntry(),
          const SizedBox(height: 20),
          const Text(
            'Choose your grade',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: grades.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.18,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final grade = grades[index];
              return _GradeCard(
                title: grade,
                icon: Icons.menu_book_rounded,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GradeScreen(grade: grade),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  title: 'Chat with Assistant',
                  icon: Icons.smart_toy_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ChatScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionCard(
                  title: 'Quizzes',
                  icon: Icons.quiz_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const QuizListScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LearningDnaSection extends StatefulWidget {
  const _LearningDnaSection();

  @override
  State<_LearningDnaSection> createState() => _LearningDnaSectionState();
}

class _LearningDnaSectionState extends State<_LearningDnaSection> {
  late Future<LearningDnaProfile> _profile;

  @override
  void initState() {
    super.initState();
    _profile = LearningDnaService().loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LearningDnaProfile>(
      future: _profile,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final profile = snapshot.data!;
        final recommendation = profile.recommendedConcept;
        final weakest = profile.weakestConcept;
        final strongest = profile.strongestConcept;
        final weakestMastery = weakest == null
            ? null
            : profile.masteryByConcept[weakest.conceptId];
        final strongestMastery = strongest == null
            ? null
            : profile.masteryByConcept[strongest.conceptId];
        final currentMastery = weakestMastery ?? strongestMastery;
        final message = profile.trackedQuestionCount < 2
            ? 'Complete more concept-linked questions to build your Learning DNA.'
            : 'Next: ${recommendation?.conceptName ?? 'Keep practising'}';
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'KAEdu Learning DNA',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Questions tracked: ${profile.trackedQuestionCount}'),
                const SizedBox(height: 8),
                if (strongest != null)
                  Text('Strongest: ${strongest.conceptName}'),
                if (weakest != null && weakestMastery != null)
                  Text(
                    'Needs practice: ${weakest.conceptName} (${weakestMastery.stateLabel})',
                  ),
                if (profile.trackedQuestionCount > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Current mastery: ${currentMastery?.stateLabel ?? MasteryState.notStarted.name}',
                  ),
                ],
                const SizedBox(height: 8),
                Text(message),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MisconceptionSection extends StatefulWidget {
  const _MisconceptionSection();

  @override
  State<_MisconceptionSection> createState() => _MisconceptionSectionState();
}

class _MisconceptionSectionState extends State<_MisconceptionSection> {
  late Future<List<MisconceptionEvidence>> _evidence;

  @override
  void initState() {
    super.initState();
    _evidence = MisconceptionService().loadEvidence();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MisconceptionEvidence>>(
      future: _evidence,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }
        final evidence = snapshot.data!.first;
        final mappedConcept = questionConcepts[evidence.conceptId];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.psychology_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      evidence.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  evidence.concept,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'You have repeated the same type of mistake ${evidence.occurrenceCount} times.',
                ),
                const SizedBox(height: 6),
                Text('Evidence: ${evidence.evidenceLevel.name}'),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: mappedConcept == null
                        ? null
                        : () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => SubjectScreen(
                                grade: mappedConcept.grade,
                                subject: mappedConcept.subject,
                              ),
                            ),
                          ),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Review Concept'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NextStudySection extends StatefulWidget {
  const _NextStudySection();

  @override
  State<_NextStudySection> createState() => _NextStudySectionState();
}

class _NextStudySectionState extends State<_NextStudySection> {
  late Future<NextStudyRecommendation> _recommendation;

  @override
  void initState() {
    super.initState();
    _recommendation = NextStudyService().loadRecommendation();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<NextStudyRecommendation>(
      future: _recommendation,
      builder: (context, snapshot) {
        final recommendation = snapshot.data;
        if (recommendation == null) return const SizedBox.shrink();
        final canReview =
            recommendation.grade != null && recommendation.subject != null;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.track_changes_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Next Best Study',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  recommendation.displayName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  recommendation.isFallback
                      ? recommendation.evidence
                      : recommendation.masteryLabel,
                ),
                if (!recommendation.isFallback &&
                    recommendation.reasons.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...recommendation.reasons
                      .take(2)
                      .map(
                        (reason) => Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text('\u2022 ${reason.title}'),
                        ),
                      ),
                ],
                if (canReview) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SubjectScreen(
                            grade: recommendation.grade!,
                            subject: recommendation.subject!,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Start Practice'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TeachBackEntry extends StatelessWidget {
  const _TeachBackEntry();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.record_voice_over_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: const Text('Teach Me Back'),
        subtitle: const Text('Explain a concept in your own words.'),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TeachBackScreen()),
        ),
      ),
    );
  }
}

class _GradesPage extends StatelessWidget {
  final List<String> grades;
  final List<Color> colors;

  const _GradesPage({super.key, required this.grades, required this.colors});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 90, 18, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: const [
                Icon(Icons.school_rounded, color: Colors.white),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pick a grade and open your syllabus journey',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: grades.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.12,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final grade = grades[index];
              return _GradeCard(
                title: grade,
                icon: Icons.menu_book_rounded,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GradeScreen(grade: grade),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AssistantPage extends StatelessWidget {
  const _AssistantPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 90, 18, 120),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Theme.of(context).colorScheme.primaryContainer,
                      ),
                      child: Icon(
                        Icons.smart_toy_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Ask your learning assistant',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Get guided help, explanations, and friendly support for your study topics.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ChatScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Open Assistant'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizPage extends StatelessWidget {
  const _QuizPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 90, 18, 120),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Theme.of(context).colorScheme.secondaryContainer,
                      ),
                      child: Icon(
                        Icons.quiz_rounded,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Practice with smart quizzes',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Test your knowledge with fun lesson-based challenges and quick scoring.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const QuizListScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start Quizzes'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final String label;

  const _FeatureChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _GradeCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _GradeCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: Theme.of(
          context,
        ).colorScheme.primary.withValues(alpha: 0.16),
        child: Ink(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const Spacer(),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Open syllabus',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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

class _QuickActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: Theme.of(
          context,
        ).colorScheme.primary.withValues(alpha: 0.16),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.16),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.16),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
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
