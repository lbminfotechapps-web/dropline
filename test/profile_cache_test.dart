import 'package:dropline/features/profile/data/models/profile_update_model.dart';
import 'package:dropline/features/profile/data/repositories/shared_preferences_profile_cache.dart';
import 'package:dropline/features/profile/domain/entities/profile_details.dart';
import 'package:dropline/features/profile/domain/entities/profile_option.dart';
import 'package:dropline/features/profile/domain/entities/profile_update.dart';
import 'package:dropline/features/profile/domain/entities/saved_profile.dart';
import 'package:dropline/features/profile/domain/entities/user_profile.dart';
import 'package:dropline/features/profile/domain/repositories/profile_repository.dart';
import 'package:dropline/features/profile/domain/usecases/update_user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

SavedProfile _profile(String name) => SavedProfile(
  update: ProfileUpdate(
    userId: 'user-1',
    details: ProfileDetails(fullName: name, addressCountryId: '8'),
    countryId: '5',
    kinName: 'Emergency contact',
    kinRelationship: 'Friend',
    kinPhoneNumber: '1234',
    jobTradeId: '4',
    healthSupport: 'Request a private conversation',
  ),
  countryName: 'Australia',
  jobTradeName: 'Carpenter',
  addressCountryName: 'Canada',
);

class _ProfileRepository implements ProfileRepository {
  @override
  Future<UserProfile> getUserProfile(String userId) =>
      throw UnimplementedError();

  final submittedNames = <String>[];
  bool failUpdate = false;

  @override
  Future<String> updateProfile(ProfileUpdate update) async {
    submittedNames.add(update.details.fullName);
    if (failUpdate) throw StateError('Network unavailable');
    return 'Saved';
  }

  @override
  Future<List<ProfileOption>> getCountries({String countryName = ''}) async =>
      const [];

  @override
  Future<List<ProfileOption>> getJobTrades() async => const [];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'posts each save and restores the latest profile for its account',
    () async {
      const cache = SharedPreferencesProfileCache();
      final repository = _ProfileRepository();
      final save = UpdateUserProfile(repository, cache);

      expect((await save(_profile('First name'))).cached, isTrue);
      expect((await save(_profile('Updated name'))).cached, isTrue);

      final restored = await cache.read('user-1');
      expect(repository.submittedNames, ['First name', 'Updated name']);
      expect(restored?.update.details.fullName, 'Updated name');
      expect(restored?.update.details.addressCountryId, '8');
      expect(restored?.update.kinPhoneNumber, '1234');
      expect(restored?.countryName, 'Australia');
      expect(restored?.jobTradeName, 'Carpenter');
      expect(restored?.addressCountryName, 'Canada');
      expect(restored?.update.healthSupport, 'Request a private conversation');
      expect(
        ProfileUpdateModel.toFields(restored!.update)['health_support'],
        'Request a private conversation',
      );
      expect(await cache.read('user-2'), isNull);
    },
  );

  test('a failed POST keeps the last confirmed profile', () async {
    const cache = SharedPreferencesProfileCache();
    final repository = _ProfileRepository();
    final save = UpdateUserProfile(repository, cache);
    await save(_profile('Confirmed name'));

    repository.failUpdate = true;
    await expectLater(save(_profile('Pending name')), throwsStateError);

    final restored = await cache.read('user-1');
    expect(restored?.update.details.fullName, 'Confirmed name');
  });
}
