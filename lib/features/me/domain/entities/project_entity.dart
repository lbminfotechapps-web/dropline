import 'package:equatable/equatable.dart';

class ProjectEntity extends Equatable {
  final String projectId;
  final String projectName;
  final String companyId;
  final String projectType;
  final String companyName;
   final String createdByName;
   final String createdById;
   final String createdByMobNo;

  const ProjectEntity({
    required this.projectId,
    required this.projectName,
    required this.companyId,
    required this.projectType,
    required this.companyName, required this.createdByName, required this.createdById, required this.createdByMobNo,
  });

  @override
  List<Object?> get props => [
    projectId,
    projectName,
    companyId,
    projectType,
    companyName,
    createdByName,
    createdById,
    createdByMobNo
  ];
}
