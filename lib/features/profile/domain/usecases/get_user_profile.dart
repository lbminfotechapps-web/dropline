import '../entities/user_profile.dart';
import '../repositories/profile_repository.dart';

class GetUserProfile {
  const GetUserProfile(this._repository);

  final ProfileRepository _repository;

  Future<UserProfile> call(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) throw StateError('Sign in to view your card.');
    return _repository.getUserProfile(id);
  }
}
