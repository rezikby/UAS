import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../widgets/profile_panel.dart';
import 'admin_overview_screen.dart';
import 'question_list_screen.dart';
import 'user_list_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.user,
    required this.onLogout,
    this.onBackToMain,
  });

  final AppUser user;
  final VoidCallback onLogout;
  final VoidCallback? onBackToMain;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  int _refreshToken = 0;

  void _onQuestionChanged() {
    setState(() => _refreshToken++);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      AdminOverviewScreen(
        user: widget.user,
        refreshToken: _refreshToken,
        onOpenQuestions: () => setState(() => _index = 1),
        onOpenUsers: () => setState(() => _index = 2),
        onBackToMain: widget.onBackToMain,
      ),
      QuestionListScreen(
        onChanged: _onQuestionChanged,
        onBackToMain: widget.onBackToMain,
      ),
      UserListScreen(onBackToMain: widget.onBackToMain),
      Scaffold(
        appBar: AppBar(
          title: const Text('Profil Admin'),
          leading: widget.onBackToMain == null
              ? null
              : BackButton(onPressed: widget.onBackToMain),
        ),
        body: ProfilePanel(user: widget.user, onLogout: widget.onLogout),
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int value) => setState(() => _index = value),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz_rounded),
            label: 'Soal',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            selectedIcon: Icon(Icons.group_rounded),
            label: 'Pengguna',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
