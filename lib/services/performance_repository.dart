import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/question_concept_mapping.dart';
import '../models/performance_attempt.dart';

class PerformanceRepository {
  static const storageKey = 'learning_dna_attempts_v1';
  final Future<SharedPreferences> _preferences;

  PerformanceRepository({Future<SharedPreferences>? preferences})
    : _preferences = preferences ?? SharedPreferences.getInstance();

  Future<void> saveAttempt(PerformanceAttempt attempt) async {
    final attempts = await loadAttempts();
    if (attempts.any((item) => item.attemptId == attempt.attemptId)) return;
    attempts.add(attempt);
    final prefs = await _preferences;
    await prefs.setString(
      storageKey,
      jsonEncode(attempts.map((item) => item.toJson()).toList()),
    );
  }

  Future<List<PerformanceAttempt>> loadAttempts() async {
    final prefs = await _preferences;
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final attempts = decoded
          .map(
            (item) => PerformanceAttempt.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
      var migrated = false;
      final migratedAttempts = attempts.map((attempt) {
        final canonicalId = legacyConceptIdAliases[attempt.conceptId];
        if (canonicalId == null) return attempt;
        migrated = true;
        return attempt.copyWith(conceptId: canonicalId);
      }).toList();
      if (migrated) {
        await prefs.setString(
          storageKey,
          jsonEncode(migratedAttempts.map((item) => item.toJson()).toList()),
        );
      }
      return migratedAttempts;
    } catch (_) {
      return [];
    }
  }

  Future<List<PerformanceAttempt>> getAttemptsForConcept(
    String conceptId,
  ) async {
    final attempts = await loadAttempts();
    return attempts.where((item) => item.conceptId == conceptId).toList();
  }

  Future<List<PerformanceAttempt>> getRecentAttempts({
    Duration window = const Duration(days: 30),
  }) async {
    final cutoff = DateTime.now().subtract(window);
    final attempts = await loadAttempts();
    return attempts.where((item) => item.timestamp.isAfter(cutoff)).toList();
  }

  Future<void> clearAttempts() async {
    final prefs = await _preferences;
    await prefs.remove(storageKey);
  }
}
