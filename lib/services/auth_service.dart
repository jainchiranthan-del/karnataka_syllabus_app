import 'package:flutter/foundation.dart';

/// Lightweight stub AuthService used when Firebase integration is disabled.
class AuthService extends ChangeNotifier {
  bool get isSignedIn => false;

  String? get userEmail => null;

  Future<void> signInWithGoogle() async {
    // No-op when Firebase is disabled. Implement real sign-in when enabling Firebase.
    debugPrint(
      'AuthService.signInWithGoogle called, but Firebase is disabled.',
    );
  }

  Future<void> signOut() async {
    debugPrint('AuthService.signOut called, but Firebase is disabled.');
  }
}
