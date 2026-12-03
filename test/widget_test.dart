import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:uas/main.dart';
import 'package:uas/quiz/screens/admin/question_form_screen.dart';

void main() {
  testWidgets('main menu opens a module and returns with its back button', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MyApp());

    expect(find.text('Gestur Tangan'), findsOneWidget);
    expect(find.text('Elektro'), findsOneWidget);
    expect(find.text('Quiz'), findsOneWidget);
    expect(find.text('Rezi'), findsOneWidget);
    expect(find.text('1062554'), findsOneWidget);
    expect(find.text('M.Fadil'), findsOneWidget);
    expect(find.text('1062547'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Rezi')).dy,
      lessThan(tester.getTopLeft(find.text('Pilih Menu')).dy),
    );
    final Finder memberRow = find
        .ancestor(of: find.text('Rezi'), matching: find.byType(Row))
        .first;
    expect(
      find.descendant(of: memberRow, matching: find.text('M.Fadil')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(FilledButton), findsNWidgets(3));

    await tester.tap(find.text('Gestur Tangan'));
    await tester.pumpAndSettle();
    expect(find.text('YOLOv11 Detection'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Menu Utama'), findsOneWidget);
  });

  testWidgets('question form fits narrow screens without overflow', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const MaterialApp(home: QuestionFormScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
