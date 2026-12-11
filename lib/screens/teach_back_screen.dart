import 'package:flutter/material.dart';

import '../data/question_concept_mapping.dart';
import '../models/learning_concept.dart';
import '../models/teach_back_attempt.dart';
import '../services/teach_back_evaluator.dart';
import '../services/ai_teach_back_evaluator.dart';
import '../services/kaedu_backend_config.dart';
import '../services/teach_back_service.dart';

class TeachBackScreen extends StatefulWidget {
  const TeachBackScreen({super.key});

  @override
  State<TeachBackScreen> createState() => _TeachBackScreenState();
}

class _TeachBackScreenState extends State<TeachBackScreen> {
  final _responseController = TextEditingController();
  late final TeachBackService _service;
  final List<LearningConcept> _concepts = questionConcepts.values.toList();
  LearningConcept? _selectedConcept;
  TeachBackAttempt? _result;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _service = TeachBackService(
      aiEvaluator: AiTeachBackEvaluator(
        endpoint: Uri.parse(
          '${KaEduBackendConfig.baseUrl}/api/v1/ai/teach-back',
        ),
      ),
    );
    _selectedConcept = _concepts.firstOrNull;
  }

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final concept = _selectedConcept;
    if (_isSaving) return;
    if (concept == null || _responseController.text.trim().isEmpty) {
      setState(
        () => _result = TeachBackEvaluator().evaluate(
          attemptId: 'teach_back_preview',
          conceptId: concept?.conceptId ?? '',
          response: _responseController.text,
        ),
      );
      return;
    }
    setState(() {
      _isSaving = true;
    });
    final result = await _service.evaluateAndSave(
      concept: concept,
      response: _responseController.text,
      attemptId: 'teach_back_${DateTime.now().microsecondsSinceEpoch}',
    );
    if (mounted) {
      setState(() {
        _result = result;
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedConcept;
    return Scaffold(
      appBar: AppBar(title: const Text('Teach Me Back')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Choose a reviewed concept',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<LearningConcept>(
              value: selected,
              isExpanded: true,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: _concepts
                  .map(
                    (concept) => DropdownMenuItem(
                      value: concept,
                      child: Text(concept.conceptName),
                    ),
                  )
                  .toList(),
              onChanged: (concept) => setState(() {
                _selectedConcept = concept;
                _result = null;
              }),
            ),
            const SizedBox(height: 24),
            Text(
              selected == null
                  ? 'Choose a concept to begin.'
                  : 'Explain ${selected.conceptName} in your own words.',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _responseController,
              minLines: 5,
              maxLines: 9,
              decoration: const InputDecoration(
                hintText: 'Write your explanation here...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isSaving ? null : _submit,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Submit explanation'),
            ),
            if (_result != null) ...[
              const SizedBox(height: 24),
              _FeedbackCard(result: _result!, concept: selected),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  final TeachBackAttempt result;
  final LearningConcept? concept;

  const _FeedbackCard({required this.result, required this.concept});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Feedback', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (concept != null) Text('Concept: ${concept!.conceptName}'),
            const SizedBox(height: 8),
            if (result.evidenceDetected.isNotEmpty)
              ...result.evidenceDetected.map(
                (evidence) => Text('\u2713 $evidence identified'),
              )
            else
              const Text('No reviewed concept evidence detected yet.'),
            const SizedBox(height: 12),
            Text(
              result.stateLabel,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('Feedback: ${result.feedback}'),
            const SizedBox(height: 6),
            if ((result.extraFields['missingIdeas'] as List?)?.isNotEmpty ??
                false)
              Text(
                'What to improve: ${(result.extraFields['missingIdeas'] as List).join(', ')}',
              ),
            if ((result.extraFields['misconceptions'] as List?)?.isNotEmpty ??
                false)
              Text(
                'Possible misunderstanding: ${(result.extraFields['misconceptions'] as List).join(', ')}',
              ),
            if (result.extraFields['nextStep'] != null)
              Text('Next step: ${result.extraFields['nextStep']}'),
            Text(
              'Evaluator confidence: ${(result.evaluatorConfidence * 100).round()}%',
            ),
          ],
        ),
      ),
    );
  }
}

extension on List<LearningConcept> {
  LearningConcept? get firstOrNull => isEmpty ? null : first;
}
