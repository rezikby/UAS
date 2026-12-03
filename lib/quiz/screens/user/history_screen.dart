import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/quiz_attempt.dart';
import '../../services/database_service.dart';
import '../../widgets/empty_state.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.userId,
    required this.refreshToken,
    this.onBackToMain,
  });

  final int userId;
  final int refreshToken;
  final VoidCallback? onBackToMain;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<QuizAttempt>> _futureAttempts;

  @override
  void initState() {
    super.initState();
    _futureAttempts = DatabaseService.instance.getAttemptsByUser(widget.userId);
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
  }

  void _load() {
    setState(() {
      _futureAttempts = DatabaseService.instance.getAttemptsByUser(
        widget.userId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Kuis'),
        leading: widget.onBackToMain == null
            ? null
            : BackButton(onPressed: widget.onBackToMain),
        actions: <Widget>[
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: FutureBuilder<List<QuizAttempt>>(
        future: _futureAttempts,
        builder: (BuildContext context, AsyncSnapshot<List<QuizAttempt>> snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final List<QuizAttempt> attempts = snapshot.data ?? <QuizAttempt>[];
          if (attempts.isEmpty) {
            return const EmptyState(
              icon: Icons.history_toggle_off_rounded,
              title: 'Belum ada riwayat',
              message:
                  'Selesaikan satu sesi kuis agar hasilnya muncul di sini.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _load();
              await _futureAttempts;
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: attempts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final QuizAttempt attempt = attempts[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            color: _scoreColor(
                              attempt.score,
                            ).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${attempt.score}',
                            style: TextStyle(
                              color: _scoreColor(attempt.score),
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Nilai ${attempt.grade}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${attempt.correctAnswers}/${attempt.totalQuestions} benar • ${attempt.points} poin',
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _formatDate(attempt.completedAt),
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.verified_rounded,
                          color: AppTheme.secondary,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 80) return AppTheme.secondary;
    if (score >= 60) return Colors.orange;
    return AppTheme.danger;
  }

  String _formatDate(DateTime date) {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String hour = date.hour.toString().padLeft(2, '0');
    final String minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} • $hour:$minute';
  }
}
