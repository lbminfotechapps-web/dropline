import '../entities/profile_option.dart';
import '../repositories/profile_repository.dart';

class LoadProfileOptions {
  const LoadProfileOptions(this._repository);

  final ProfileRepository _repository;

  Future<List<ProfileOption>> countries({String countryName = ''}) =>
      _repository.getCountries(countryName: countryName);

  Future<List<ProfileOption>> jobTrades() => _repository.getJobTrades();
}
