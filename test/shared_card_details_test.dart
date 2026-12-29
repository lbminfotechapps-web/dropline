import 'package:dropline/features/certificate/data/shared_profile_model.dart';
import 'package:dropline/features/certificate/presentation/pages/dropline_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows shared details and respects unshared fields', (tester) async {
    final profile = SharedProfileModel.fromJson({
      'fld_name': 'Alex',
      'fld_is_name_share': '1',
      'fld_email': 'hidden@example.com',
      'fld_is_email_share': '0',
      'fld_address_line_1': '42 Example Street',
      'fld_address_share': '1',
      'certificate_details': [
        {'fld_certificate_name': 'Safety certificate'},
      ],
    });

    await tester.pumpWidget(MaterialApp(
      home: DroplineCard(receivedCards: [
        DroplineCardItem(
          name: 'Sender',
          phone: '1234567890',
          designation: '',
          sharedProfile: profile,
        ),
      ]),
    ));
    await tester.tap(find.text('Received'));
    await tester.pumpAndSettle();
    expect(find.text('Sender'), findsOneWidget);
    expect(find.text('1234567890'), findsOneWidget);
    await tester.tap(find.text('View details'));
    await tester.pumpAndSettle();
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('42 Example Street'), findsOneWidget);
    expect(find.text('Safety certificate'), findsOneWidget);
    expect(find.text('hidden@example.com'), findsNothing);
  });
}
