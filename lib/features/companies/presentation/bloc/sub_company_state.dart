import 'package:dropline/features/companies/domain/entities/company_entity.dart';
import 'package:dropline/features/companies/domain/entities/invite_people_entity.dart';

import 'package:equatable/equatable.dart';
import '../../domain/entities/sub_company_entity.dart';

abstract class SubCompanyState extends Equatable {
  const SubCompanyState();

  @override
  List<Object?> get props => [];
}

class SubCompanyInitial extends SubCompanyState {}

class SubCompanyLoading extends SubCompanyState {}

class SubCompanySuccess extends SubCompanyState {
  const SubCompanySuccess(this.subCompany);
  final SubCompanyEntity subCompany;

  @override
  List<Object?> get props => [subCompany];
}


class GetCompanySuccess extends SubCompanyState {
  const GetCompanySuccess(this.companies);
  final List<CompanyEntity> companies;

  @override
  List<Object?> get props => [companies];
}

class SubCompanyError extends SubCompanyState {
  final String message;

  const SubCompanyError(this.message);

  @override
  List<Object?> get props => [message];
}


class GetInvitePeopleSuccess extends SubCompanyState {
  final InvitePeopleResponseEntity response;

  const GetInvitePeopleSuccess(this.response);

  @override
  List<Object?> get props => [response];
}