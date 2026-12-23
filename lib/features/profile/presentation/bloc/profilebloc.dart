import 'package:dropline/core/utility/error_message.dart';
import 'package:dropline/features/profile/domain/usecases/get_user_profile.dart';

import 'package:dropline/features/profile/presentation/bloc/profileevent.dart';
import 'package:dropline/features/profile/presentation/bloc/profilestate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class Profilebloc extends Bloc<Profileevent, Profilestate> {
  final GetUserProfile getUserProfile;

  Profilebloc({required this.getUserProfile}) : super(const Profilestate()) {
    on<GetMyProfileEvent>(_onGetProfile);
  }

  Future<void> _onGetProfile(
    GetMyProfileEvent event,
    Emitter<Profilestate> emit,
  ) async {
    emit(state.copyWith(status: Profilestatus.loading));

    try {
      final profile = await getUserProfile(event.userId);

      emit(state.copyWith(status: Profilestatus.success, userProfile: profile));
    } catch (e) {
      emit(
        state.copyWith(
          status: Profilestatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }
}
