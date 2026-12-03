import 'package:flutter/material.dart';

import 'core/app_constants.dart';
import 'core/app_theme.dart';
import 'models/app_user.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth/login_screen.dart';
import 'screens/user/user_shell.dart';
import 'services/auth_service.dart';

class QuizPboApp extends StatefulWidget {
  const QuizPboApp({super.key, this.onBackToMain});

  final VoidCallback? onBackToMain;

  @override
  State<QuizPboApp> createState() => _QuizPboAppState();
}

class _QuizPboAppState extends State<QuizPboApp> {
  final AuthService _authService = AuthService();
  AppUser? _currentUser;

  void _onAuthenticated(AppUser user) {
    setState(() => _currentUser = user);
  }

  void _logout() {
    _authService.logout();
    setState(() => _currentUser = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _buildHome(),
      ),
    );
  }

  Widget _buildHome() {
    final AppUser? user = _currentUser;
    if (user == null) {
      return LoginScreen(
        key: const ValueKey<String>('login'),
        authService: _authService,
        onAuthenticated: _onAuthenticated,
        onBackToMain: widget.onBackToMain,
      );
    }

    if (user is AdminUser) {
      return AdminShell(
        key: const ValueKey<String>('admin'),
        user: user,
        onLogout: _logout,
        onBackToMain: widget.onBackToMain,
      );
    }

    return UserShell(
      key: const ValueKey<String>('user'),
      user: user as RegularUser,
      onLogout: _logout,
      onBackToMain: widget.onBackToMain,
    );
  }
}
