import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  final AuthService authService;
  final Widget authenticatedChild;

  const AuthGate({
    super.key,
    required this.authService,
    required this.authenticatedChild,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    widget.authService.restoreSession();
    widget.authService.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    widget.authService.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.authService.state) {
      case AuthState.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AuthState.signedOut:
        return LoginScreen(authService: widget.authService);
      case AuthState.signedIn:
        return widget.authenticatedChild;
    }
  }
}
