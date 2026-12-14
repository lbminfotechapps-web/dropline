import 'package:dropline/features/profile/domain/entities/user_profile.dart';
import 'package:equatable/equatable.dart';

enum Profilestatus { initial, loading, success, failure }

class Profilestate extends Equatable {
  final Profilestatus status;
  final String? errorMessage;

  final UserProfile? userProfile;

  const Profilestate({
    this.status = Profilestatus.initial,
    this.errorMessage,
    this.userProfile,
  });

  Profilestate copyWith({
    Profilestatus? status,
    String? errorMessage,
    final UserProfile? userProfile,
  }) {
    return Profilestate(
      status: status ?? this.status,
      errorMessage: errorMessage,
      userProfile: userProfile ?? this.userProfile,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, userProfile];
}
