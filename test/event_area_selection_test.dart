import 'package:dropline/features/event/presentation/pages/event_area.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('area selector offers existing areas without creating new ones', (tester) async {
    final repository = EventHierarchyRepository(
      projectId: '1',
      areas: [const EventArea(id: 'a', name: 'Building A')],
      loadCategories: () async => [],
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: EventHierarchySheet(
      projectName: 'Project', repository: repository,
    ))));
    expect(find.text('New'), findsNothing);
    await tester.tap(find.text('Select area'));
    await tester.pumpAndSettle();
    expect(find.text('Building A'), findsOneWidget);
    expect(find.text('New'), findsNothing);
    await tester.tap(find.text('Building A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use area'));
    await tester.pumpAndSettle();
    expect(find.text('Building A'), findsWidgets);
  });

  testWidgets('selecting an event returns directly to the summary', (tester) async {
    final repository = EventHierarchyRepository(
      projectId: '1',
      categories: [EventCategory('c', 'Safety', [const EventChoice('e', 'Inspection', 'c', 'p', '0')])],
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: EventHierarchySheet(
      projectName: 'Project', repository: repository,
    ))));
    await tester.tap(find.text('Select category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Safety'));
    await tester.pumpAndSettle();
    expect(find.text('Use event'), findsNothing);
    await tester.tap(find.text('Inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Add event'), findsWidgets);
    expect(find.text('Inspection'), findsOneWidget);
  });
}
