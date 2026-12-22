import 'package:dropline/features/profile/domain/entities/profile_details.dart';
import 'package:dropline/features/profile/domain/entities/profile_option.dart';
import 'package:dropline/features/profile/presentation/pages/personal_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('work country defaults the phone and address country', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PersonalDetailsPage(
      workCountryCode: 'IN',
      countries: [ProfileOption(id: '12', name: 'India')],
    )));
    await tester.pumpAndSettle();
    expect(find.text('+91'), findsOneWidget);
    await tester.tap(find.text('Address'));
    await tester.pumpAndSettle();
    expect(find.text('India'), findsOneWidget);
  });

  testWidgets('saved phone and address countries take precedence', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PersonalDetailsPage(
      workCountryCode: 'IN',
      details: ProfileDetails(countrycode: '+44', addressCountryId: '7'),
      countries: [ProfileOption(id: '7', name: 'United Kingdom'), ProfileOption(id: '12', name: 'India')],
    )));
    await tester.pumpAndSettle();
    expect(find.text('+44'), findsOneWidget);
    await tester.tap(find.text('Address'));
    await tester.pumpAndSettle();
    expect(find.text('United Kingdom'), findsOneWidget);
  });
}
