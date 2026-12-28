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
    expect(find.text('Use area'), findsNothing);
    expect(find.text('Choose category'), findsOneWidget);
    expect(find.text('Building A'), findsWidgets);
  });

  testWidgets('a leaf at each hierarchy depth opens categories', (tester) async {
    for (var depth = 1; depth <= 4; depth++) {
      final areas = List.generate(depth, (i) => EventArea(
        id: '$i', name: 'Area $i', parentId: i == 0 ? null : '${i - 1}',
      ));
      final repository = EventHierarchyRepository(projectId: '1', areas: areas);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: EventHierarchySheet(
        key: ValueKey(depth), projectName: 'Project', repository: repository,
      ))));
      await tester.tap(find.text('Select area'));
      await tester.pumpAndSettle();
      for (var i = 0; i < depth; i++) {
        await tester.tap(find.text('Area $i').last);
        await tester.pumpAndSettle();
      }
      expect(find.text('Choose category'), findsOneWidget);
      expect(find.text('Use area'), findsNothing);
      expect(find.text(areas.map((area) => area.name).join(' > ')), findsOneWidget);
    }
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
