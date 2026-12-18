import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecase/submit_sub_company_usecase.dart';
import 'sub_company_event.dart';
import 'sub_company_state.dart';

class SubCompanyBloc extends Bloc<SubCompanyEvent, SubCompanyState> {
  final SubmitSubCompanyUsecase submitSubCompanyUsecase;
  int _invitationRequest = 0;

  SubCompanyBloc(this.submitSubCompanyUsecase) : super(SubCompanyInitial()) {
    on<SubmitSubCompanyEvent>(_submitSubCompany);
    on<GetCompanyEvent>(_getCompany);
    on<GetInvitePeopleEvent>(_onGetInvitedPeople);
  }

  Future<void> _submitSubCompany(
    SubmitSubCompanyEvent event,
    Emitter<SubCompanyState> emit,
  ) async {
    emit(SubCompanyLoading());

    try {
      final result = await submitSubCompanyUsecase(
        loginUserId: event.loginUserId,
        companyId: event.companyId,
        projectId: event.projectId,
        tradeId: event.tradeId,
        subCompanyName: event.subCompanyName,
        contractorType: event.contractType,
        otherTradeName: event.otherTradeName,
      );

      emit(SubCompanySuccess(result));
    } catch (e) {
      emit(SubCompanyError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  FutureOr<void> _getCompany(
    GetCompanyEvent event,
    Emitter<SubCompanyState> emit,
  ) async {
    emit(SubCompanyLoading());

    try {
      final result = await submitSubCompanyUsecase.getMainCompany(
        loginUserId: event.loginUserId,
      );

      emit(GetCompanySuccess(result));
    } catch (e) {
      emit(SubCompanyError(e.toString().replaceFirst('Exception: ', '')));
    }
  }

  FutureOr<void> _onGetInvitedPeople(
    GetInvitePeopleEvent event,
    Emitter<SubCompanyState> emit,
  ) async {
    final request = ++_invitationRequest;
    emit(SubCompanyLoading());

    try {
      final result = await submitSubCompanyUsecase.getInvitePeopleList(
        loginUserId: event.loginUserId,
        companyId: event.companyId,
        projectId: event.projectId,
        type: event.type
      );

      if (request == _invitationRequest) emit(GetInvitePeopleSuccess(result));
    } catch (e) {
      if (request == _invitationRequest) {
        emit(SubCompanyError(e.toString().replaceFirst('Exception: ', '')));
      }
    }
  }
}
