import 'package:dropline/core/utility/error_message.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/company_admin_entity.dart';
import '../../domain/usecase/submit_company_admin_usecase.dart';

import 'package:equatable/equatable.dart';

// Add your CompanyAdminRequest import.

abstract class CompanyAdminEvent extends Equatable {
  const CompanyAdminEvent();

  @override
  List<Object?> get props => [];
}

class SubmitCompanyAdminEvent extends CompanyAdminEvent {
  final CompanyAdminRequest request;

  const SubmitCompanyAdminEvent(this.request);

  @override
  List<Object?> get props => [request];
}

class InvitePeopleEvent extends CompanyAdminEvent {
  final Map<String, dynamic> jsonData;

  const InvitePeopleEvent(this.jsonData);

  @override
  List<Object?> get props => [jsonData];
}

abstract class CompanyAdminState extends Equatable {
  const CompanyAdminState();

  @override
  List<Object?> get props => [];
}

class InvitePeopleLoading extends CompanyAdminState {}

class InvitePeopleSuccess extends CompanyAdminState {}

class InvitePeopleError extends CompanyAdminState {
  final String message;

  const InvitePeopleError(this.message);

  @override
  List<Object?> get props => [message];
}

class CompanyAdminInitial extends CompanyAdminState {}

class CompanyAdminLoading extends CompanyAdminState {}

class CompanyAdminSuccess extends CompanyAdminState {
  final CompanyAdminEntity admin;

  const CompanyAdminSuccess(this.admin);

  @override
  List<Object?> get props => [admin];
}

class CompanyAdminError extends CompanyAdminState {
  final String message;

  const CompanyAdminError(this.message);

  @override
  List<Object?> get props => [message];
}

class CompanyAdminBloc extends Bloc<CompanyAdminEvent, CompanyAdminState> {
  final SubmitCompanyAdminUsecase submitCompanyAdminUsecase;

  CompanyAdminBloc(this.submitCompanyAdminUsecase)
    : super(CompanyAdminInitial()) {
    on<SubmitCompanyAdminEvent>(_submitCompanyAdmin);
    on<InvitePeopleEvent>(_onInvitePeople);
  }

  Future<void> _submitCompanyAdmin(
    SubmitCompanyAdminEvent event,
    Emitter<CompanyAdminState> emit,
  ) async {
    if (state is CompanyAdminLoading) return;

    emit(CompanyAdminLoading());

    try {
      final result = await submitCompanyAdminUsecase(event.request);

      emit(CompanyAdminSuccess(result));
    } catch (e) {
      emit(CompanyAdminError(displayErrorMessage(e)));
    }
  }

  Future<void> _onInvitePeople(
    InvitePeopleEvent event,
    Emitter<CompanyAdminState> emit,
  ) async {
    if (state is InvitePeopleLoading) return;

    emit(InvitePeopleLoading());

    try {
      await submitCompanyAdminUsecase.invitePerson(event.jsonData);

      emit(InvitePeopleSuccess());
    } catch (e) {
      emit(InvitePeopleError(displayErrorMessage(e)));
    }
  }
}
