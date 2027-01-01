import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2027, 1, 1, 9);

  test('keeps a clock-in from today', () {
    expect(
      SecureStorage.isPreviousDayPunch({
        'local_session_date': '2027-01-01',
      }, today),
      isFalse,
    );
  });

  test('expires a clock-in from a previous year', () {
    expect(
      SecureStorage.isPreviousDayPunch({
        'local_session_date': '2026-12-31',
      }, today),
      isTrue,
    );
  });

  test('uses legacy punch dates when no local date is saved', () {
    expect(
      SecureStorage.isPreviousDayPunch({'fld_date': '31/12/2026'}, today),
      isTrue,
    );
    expect(
      SecureStorage.isPreviousDayPunch({'fld_date': '01-01-2027'}, today),
      isFalse,
    );
  });

  test('preserves a session whose date cannot be determined', () {
    expect(SecureStorage.isPreviousDayPunch({'fld_date': ''}, today), isFalse);
  });
}
