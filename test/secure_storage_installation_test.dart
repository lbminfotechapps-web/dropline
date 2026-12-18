import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fresh installation clears the old session only once', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      SecureStorage.loginResponseKey: 'old login',
      SecureStorage.punchInResponseKey: 'old punch',
      'unrelated': 'keep',
    });
    const rawStorage = FlutterSecureStorage();
    final storage = SecureStorage(rawStorage);

    await storage.resetSessionOnFreshIosInstall();
    expect(await rawStorage.read(key: SecureStorage.loginResponseKey), isNull);
    expect(await rawStorage.read(key: SecureStorage.punchInResponseKey), isNull);
    expect(await rawStorage.read(key: 'unrelated'), 'keep');

    await rawStorage.write(key: SecureStorage.loginResponseKey, value: 'new');
    await storage.resetSessionOnFreshIosInstall();
    expect(await rawStorage.read(key: SecureStorage.loginResponseKey), 'new');
  });
}
