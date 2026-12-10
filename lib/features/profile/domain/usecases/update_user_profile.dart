import '../entities/saved_profile.dart';
import '../repositories/profile_cache.dart';
import '../repositories/profile_repository.dart';

class UpdateUserProfile {
  const UpdateUserProfile(this._repository, this._cache);

  final ProfileRepository _repository;
  final ProfileCache _cache;

  Future<({String message, bool cached})> call(SavedProfile profile) async {
    final update = profile.update;
    if (update.userId.trim().isEmpty) {
      throw StateError('Sign in to save your profile.');
    }
    final message = await _repository.updateProfile(update);
    try {
      await _cache.write(profile);
      return (message: message, cached: true);
    } catch (_) {
      return (message: message, cached: false);
    }
  }
}
