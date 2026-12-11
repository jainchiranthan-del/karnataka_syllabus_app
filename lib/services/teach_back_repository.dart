import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/teach_back_attempt.dart';

class TeachBackRepository {
  static const storageKey = 'teach_back_attempts_v1';
  final Future<SharedPreferences> _preferences;

  TeachBackRepository({Future<SharedPreferences>? preferences})
    : _preferences = preferences ?? SharedPreferences.getInstance();

  Future<void> saveAttempt(TeachBackAttempt attempt) async {
    final attempts = await loadAttempts();
    if (attempts.any((item) => item.attemptId == attempt.attemptId)) return;
    attempts.add(attempt);
    final prefs = await _preferences;
    await prefs.setString(
      storageKey,
      jsonEncode(attempts.map((item) => item.toJson()).toList()),
    );
  }

  Future<List<TeachBackAttempt>> loadAttempts() async {
    final prefs = await _preferences;
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final attempts = <TeachBackAttempt>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          final attempt = TeachBackAttempt.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (!attempts.any((saved) => saved.attemptId == attempt.attemptId)) {
            attempts.add(attempt);
          }
        } catch (_) {
          // Ignore one malformed record without losing valid history.
        }
      }
      return attempts;
    } catch (_) {
      return [];
    }
  }

  Future<void> clearAttempts() async {
    final prefs = await _preferences;
    await prefs.remove(storageKey);
  }
}
