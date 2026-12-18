import 'package:equatable/equatable.dart';

abstract class SubCompanyEvent extends Equatable {
  const SubCompanyEvent();

  @override
  List<Object?> get props => [];
}

class SubmitSubCompanyEvent extends SubCompanyEvent {
  final String loginUserId;
  final String companyId;
  final String projectId;
  final String tradeId;
  final String subCompanyName;
  final String contractType;
  final String otherTradeName;

  const SubmitSubCompanyEvent({
    required this.loginUserId,
    required this.companyId,
    required this.projectId,
    required this.tradeId,
    required this.subCompanyName,
    required this.contractType,
    this.otherTradeName = '',
  });

  @override
  List<Object?> get props => [
    loginUserId,
    companyId,
    projectId,
    tradeId,
    subCompanyName,
    contractType,
    otherTradeName,
  ];
}

class GetCompanyEvent extends SubCompanyEvent {
  final String loginUserId;

  const GetCompanyEvent({required this.loginUserId});

  @override
  List<Object?> get props => [loginUserId];
}

class GetInvitePeopleEvent extends SubCompanyEvent {
  final String loginUserId;
  final String companyId;
  final String projectId;
  final String type;

  const GetInvitePeopleEvent({
    required this.loginUserId,
    this.companyId = '',
    this.projectId = '',
     this.type ='',
  });

  @override
  List<Object?> get props => [loginUserId, companyId, projectId];
}
