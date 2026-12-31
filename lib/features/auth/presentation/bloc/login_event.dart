import 'package:equatable/equatable.dart';

abstract class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object?> get props => [];
}

class SubmitLoginEvent extends LoginEvent {
  final String name;
  final String mobileNumber;
  final String mobileInfo;
  final String fcmToken;
  final String otp;
  final String macAddress;

  const SubmitLoginEvent({
    required this.name,
    required this.mobileNumber,
    this.mobileInfo = 'test',
    this.fcmToken = '',
    this.otp = '',
    required this.macAddress,
  });

  @override
  List<Object?> get props => [name, mobileNumber, mobileInfo, fcmToken, otp];
}

class LoginVerifyEvent extends LoginEvent {
  final String mobileNumber;

  final String otp;

  const LoginVerifyEvent({required this.mobileNumber, this.otp = ''});

  @override
  List<Object?> get props => [mobileNumber, otp];
}
