import 'package:dropline/core/utility/error_message.dart';
import 'dart:async';

import 'package:dropline/features/certificate/domain/usecases/certificate_usecase.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_event.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class Areabloc extends Bloc<CertificateEvent, Certificatestate> {
  final CertificateUsecase areausecase;
  int _latestCertificateRequest = 0;

  Areabloc({required this.areausecase}) : super(const Certificatestate()) {
    on<StoreCertificateEvent>(_onStoreCertificate);
    on<GetCertificateEvent>(_onGetCertificates);
    on<GetSentReceivedCardEvent>(_onGetSentReceivedCard);
    on<ShareCertificateInvite>(_onShareCertificate);
    on<GetSentReceivedCertificateEvent>(_onGetShareReceivedCertificates);
  }

  Future<void> _onStoreCertificate(
    StoreCertificateEvent event,
    Emitter<Certificatestate> emit,
  ) async {
    emit(state.copyWith(status: CertificateStatus.loading));

    try {
      await areausecase.storeCertificateData(event.jsonData);

      emit(state.copyWith(status: CertificateStatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: CertificateStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onGetCertificates(
    GetCertificateEvent event,
    Emitter<Certificatestate> emit,
  ) async {
    final request = ++_latestCertificateRequest;

    try {
      emit(const Certificatestate(status: CertificateStatus.loading));

      final response = await areausecase.getCertificateList(
        event.userId,
        event.type,
      );
      if (request != _latestCertificateRequest) return;

      emit(
        state.copyWith(
          status: CertificateStatus.success,
          certificates: response,
          errorMessage: '',
        ),
      );
    } catch (e, stackTrace) {
      if (request != _latestCertificateRequest) return;
      debugPrint('GET CERTIFICATE ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      emit(
        state.copyWith(
          status: CertificateStatus.failure,
          errorMessage: 'Unable to load certificates.',
        ),
      );
    }
  }

  FutureOr<void> _onGetSentReceivedCard(
    GetSentReceivedCardEvent event,
    Emitter<Certificatestate> emit,
  ) async {
    emit(state.copyWith(status: CertificateStatus.loading));

    try {
      final profile = await areausecase.getSentReceivedCardList(
        event.userId,
        event.type,
      );

      emit(
        state.copyWith(
          status: CertificateStatus.success,
          sharedProfileResponseEntity: profile,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: CertificateStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onShareCertificate(
    ShareCertificateInvite event,
    Emitter<Certificatestate> emit,
  ) async {
    emit(state.copyWith(status: CertificateStatus.loading));

    try {
      await areausecase.shareCertificateInvite(event.jsonData);

      emit(state.copyWith(status: CertificateStatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: CertificateStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }

  FutureOr<void> _onGetShareReceivedCertificates(
    GetSentReceivedCertificateEvent event,
    Emitter<Certificatestate> emit,
  ) async {
    emit(state.copyWith(status: CertificateStatus.loading));

    try {
      final certificates = await areausecase.getSentReceivedCertificateList(
        event.userId,
        event.sendTo,
        event.type,
      );

      emit(
        state.copyWith(
          status: CertificateStatus.success,
          sharerceivedCertificates: certificates,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: CertificateStatus.failure,
          errorMessage: displayErrorMessage(e),
        ),
      );
    }
  }
}
