import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:uas/elektro/firebase/auth_service.dart';
import 'package:uas/elektro/firebase/home_screen.dart';
import 'package:uas/elektro/firebase/login_screen.dart';
import 'package:uas/firebase_options.dart';
import 'package:uas/quiz/app.dart';
import 'package:uas/quiz/services/database_factory_setup.dart';
import 'package:uas/quiz/services/database_service.dart';
import 'package:uas/yolo/camera.dart';

void main() {
  configureDatabaseFactory();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Menu Utama',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const MainMenuPage(),
    );
  }
}

class MainMenuPage extends StatelessWidget {
  const MainMenuPage({super.key});

  void _openPage(
    BuildContext context,
    Widget Function(VoidCallback) pageBuilder,
  ) {
    final NavigatorState navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => pageBuilder(() => navigator.pop()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Menu Utama')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Anggota Kelompok',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Expanded(
                      child: _MemberCard(
                        imagePath: 'assets/team/rezi_1062554.png',
                        name: 'Rezi',
                        nim: '1062554',
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: _MemberCard(
                        imagePath: 'assets/team/m_fadil_1062547.png',
                        name: 'M.Fadil',
                        nim: '1062547',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Pilih Menu',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Pilih fitur yang ingin dibuka.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: () => _openPage(
                    context,
                    (onBackToMain) => _YoloPage(onBackToMain: onBackToMain),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Gestur Tangan'),
                  style: _buttonStyle,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => _openPage(
                    context,
                    (onBackToMain) => _ElektroPage(onBackToMain: onBackToMain),
                  ),
                  icon: const Icon(Icons.electric_bolt_outlined),
                  label: const Text('Elektro'),
                  style: _buttonStyle,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => _openPage(
                    context,
                    (onBackToMain) => _QuizPage(onBackToMain: onBackToMain),
                  ),
                  icon: const Icon(Icons.quiz_outlined),
                  label: const Text('Quiz'),
                  style: _buttonStyle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ButtonStyle get _buttonStyle => FilledButton.styleFrom(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  );
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.imagePath,
    required this.name,
    required this.nim,
  });

  final String imagePath;
  final String name;
  final String nim;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 0.72,
            child: Image.asset(
              imagePath,
              fit: BoxFit.cover,
              semanticLabel: 'Foto $name',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  nim,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _YoloPage extends StatelessWidget {
  const _YoloPage({required this.onBackToMain});

  final VoidCallback onBackToMain;

  @override
  Widget build(BuildContext context) {
    return MainApp(onBackToMain: onBackToMain);
  }
}

class _ElektroPage extends StatefulWidget {
  const _ElektroPage({required this.onBackToMain});

  final VoidCallback onBackToMain;

  @override
  State<_ElektroPage> createState() => _ElektroPageState();
}

class _ElektroPageState extends State<_ElektroPage> {
  late final Future<void> _firebaseReady = _initializeFirebase();

  Future<void> _initializeFirebase() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _firebaseReady,
      builder: (context, initialization) {
        if (initialization.hasError) {
          return _ModuleStatusPage(
            title: 'Elektro',
            onBackToMain: widget.onBackToMain,
            child: _ModuleError(
              message: 'Gagal membuka Elektro: ${initialization.error}',
            ),
          );
        }
        if (initialization.connectionState != ConnectionState.done) {
          return _ModuleStatusPage(
            title: 'Elektro',
            onBackToMain: widget.onBackToMain,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        return StreamBuilder(
          stream: AuthService().authStateChanges,
          builder: (context, auth) {
            if (auth.connectionState == ConnectionState.waiting) {
              return _ModuleStatusPage(
                title: 'Elektro',
                onBackToMain: widget.onBackToMain,
                child: const Center(child: CircularProgressIndicator()),
              );
            }
            return auth.hasData
                ? HomeScreen(onBackToMain: widget.onBackToMain)
                : LoginScreen(onBackToMain: widget.onBackToMain);
          },
        );
      },
    );
  }
}

class _QuizPage extends StatefulWidget {
  const _QuizPage({required this.onBackToMain});

  final VoidCallback onBackToMain;

  @override
  State<_QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<_QuizPage> {
  late final Future<Object> _databaseReady = DatabaseService.instance.database;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Object>(
      future: _databaseReady,
      builder: (context, database) {
        if (database.hasError) {
          return _ModuleStatusPage(
            title: 'Quiz',
            onBackToMain: widget.onBackToMain,
            child: _ModuleError(
              message: 'Gagal membuka Quiz: ${database.error}',
            ),
          );
        }
        if (database.connectionState != ConnectionState.done) {
          return _ModuleStatusPage(
            title: 'Quiz',
            onBackToMain: widget.onBackToMain,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        return QuizPboApp(onBackToMain: widget.onBackToMain);
      },
    );
  }
}

class _ModuleStatusPage extends StatelessWidget {
  const _ModuleStatusPage({
    required this.title,
    required this.onBackToMain,
    required this.child,
  });

  final String title;
  final VoidCallback onBackToMain;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(onPressed: onBackToMain),
      ),
      body: child,
    );
  }
}

class _ModuleError extends StatelessWidget {
  const _ModuleError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
