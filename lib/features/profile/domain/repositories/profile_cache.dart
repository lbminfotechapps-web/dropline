import '../entities/saved_profile.dart';

abstract class ProfileCache {
  Future<SavedProfile?> read(String userId);
  Future<void> write(SavedProfile profile);
}
