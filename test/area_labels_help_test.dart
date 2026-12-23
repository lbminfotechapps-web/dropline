import 'package:dropline/features/project_setup/presentation/pages/area_labels.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Area help opens once per project and remains available', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Future<void> openProject(String id) async {
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(id),
        home: AreaLabels(projectId: id, projectName: 'Project'),
      ));
      await tester.pumpAndSettle();
    }

    await openProject('first');
    expect(find.text('How areas work'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await openProject('first');
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.byTooltip('How areas work'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await openProject('second');
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
