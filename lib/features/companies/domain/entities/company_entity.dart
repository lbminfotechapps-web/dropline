import 'package:equatable/equatable.dart';

class CompanyEntity extends Equatable {
  final String companyId;
  final String companyName;

  const CompanyEntity({
    required this.companyId,
    required this.companyName,
  });

  @override
  List<Object?> get props => [companyId, companyName];
}