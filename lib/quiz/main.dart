import 'package:flutter/material.dart';

import 'app.dart';
import 'services/database_factory_setup.dart';
import 'services/database_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDatabaseFactory();
  await DatabaseService.instance.database;
  runApp(const QuizPboApp());
}
