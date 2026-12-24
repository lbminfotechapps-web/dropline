import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CertificateEntity certificate(String date, {String flag = '1'}) =>
      CertificateEntity(
        certificateId: '1',
        certificateName: 'Certificate',
        expiryDate: date,
        issuedBy: '',
        expiryFlag: flag,
        certificateFile: '',
      );

  final today = DateTime(2026, 12, 24, 18);

  test('compares day-first and ISO expiry dates by calendar day', () {
    expect(certificate('25-12-2026').isExpired(now: today), isFalse);
    expect(certificate('24-12-2026').isExpired(now: today), isFalse);
    expect(certificate('23-12-2026').isExpired(now: today), isTrue);
    expect(certificate('2026-12-23').isExpired(now: today), isTrue);
  });

  test('does not mark no-expiry or unrecognized dates as expired', () {
    expect(certificate('2020-01-01', flag: '0').isExpired(now: today), isFalse);
    expect(certificate('').isExpired(now: today), isFalse);
    expect(certificate('invalid').isExpired(now: today), isFalse);
  });
}
