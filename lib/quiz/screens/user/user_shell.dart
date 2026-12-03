import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../models/quiz_attempt.dart';
import '../../services/quiz_service.dart';
import '../../widgets/profile_panel.dart';
import '../quiz/quiz_screen.dart';
import 'history_screen.dart';
import 'user_overview_screen.dart';

class UserShell extends StatefulWidget {
  const UserShell({
    super.key,
    required this.user,
    required this.onLogout,
    this.onBackToMain,
  });

  final RegularUser user;
  final VoidCallback onLogout;
  final VoidCallback? onBackToMain;

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _index = 0;
  int _refreshToken = 0;

  Future<void> _startQuiz(String category, String difficulty, int count) async {
    try {
      final QuizSession session = await QuizService().createRandomSession(
        count: count,
        category: category,
        difficulty: difficulty,
      );
      if (!mounted) return;
      final QuizAttempt? attempt = await Navigator.of(context)
          .push<QuizAttempt>(
            MaterialPageRoute<QuizAttempt>(
              builder: (_) =>
                  QuizScreen(userId: widget.user.id!, session: session),
            ),
          );
      if (attempt != null) {
        setState(() {
          widget.user.totalPoints += attempt.points;
          _refreshToken++;
        });
      }
    } on ArgumentError {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada soal yang sesuai dengan filter tersebut.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kuis tidak dapat dimulai. Silakan coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      UserOverviewScreen(
        user: widget.user,
        onStartQuiz: _startQuiz,
        onBackToMain: widget.onBackToMain,
      ),
      HistoryScreen(
        userId: widget.user.id!,
        refreshToken: _refreshToken,
        onBackToMain: widget.onBackToMain,
      ),
      Scaffold(
        appBar: AppBar(
          title: const Text('Profil'),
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
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Riwayat',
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
