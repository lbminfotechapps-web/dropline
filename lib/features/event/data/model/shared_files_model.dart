import '../../domain/entities/shared_files_entity.dart';

class SharedFilesResponseModel extends SharedFilesResponseEntity {
  const SharedFilesResponseModel({
    required super.status,
    required super.message,
    required super.result,
  });

  factory SharedFilesResponseModel.fromJson(Map<String, dynamic> json) {
    final resultJson = json['result'];

    return SharedFilesResponseModel(
      status: json['status'] == true,
      message: json['message']?.toString() ?? '',
      result: resultJson is List
          ? resultJson.map((item) {
              return SharedFileModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
            }).toList()
          : <SharedFileModel>[],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'result': result.map(_sharedFileToJson).toList(),
    };
  }
}

class SharedFileModel extends SharedFileEntity {
  const SharedFileModel({
    required super.fileShareId,
    required super.id,
    required super.sharedToUserId,
    required super.fileId,
    required super.fileType,
    required super.date,
    required super.notesArray,
    required super.filesArray,
  });

  factory SharedFileModel.fromJson(Map<String, dynamic> json) {
    final notesJson = json['notes_array'];
    final filesJson = json['files_array'];

    return SharedFileModel(
      fileShareId: json['fld_file_share_id']?.toString() ?? '',
      id: json['fld_id']?.toString() ?? '',
      sharedToUserId: json['fld_shared_to_user_id']?.toString() ?? '',
      fileId: json['fld_file_id']?.toString() ?? '',
      fileType: json['fld_file_type']?.toString() ?? '',
      date: json['fld_date']?.toString() ?? '',
      notesArray: notesJson is List
          ? List<dynamic>.from(notesJson)
          : <dynamic>[],
      filesArray: filesJson is List
          ? filesJson.map((item) {
              return SharedFileDetailModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              );
            }).toList()
          : <SharedFileDetailModel>[],
    );
  }

  Map<String, dynamic> toJson() => _sharedFileToJson(this);
}

class SharedFileDetailModel extends SharedFileDetailEntity {
  const SharedFileDetailModel({
    required super.projectInpuchFileId,
    required super.type,
    required super.fileName,
  });

  factory SharedFileDetailModel.fromJson(Map<String, dynamic> json) {
    return SharedFileDetailModel(
      // Key spelling follows the API response exactly.
      projectInpuchFileId: json['fld_project_inpcuh_file_id']?.toString() ?? '',
      type: json['fld_type']?.toString() ?? '',
      fileName: json['fld_file_name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => _sharedFileDetailToJson(this);
}

Map<String, dynamic> _sharedFileToJson(SharedFileEntity item) {
  return {
    'fld_file_share_id': item.fileShareId,
    'fld_id': item.id,
    'fld_shared_to_user_id': item.sharedToUserId,
    'fld_file_id': item.fileId,
    'fld_file_type': item.fileType,
    'fld_date': item.date,
    'notes_array': item.notesArray,
    'files_array': item.filesArray.map(_sharedFileDetailToJson).toList(),
  };
}

Map<String, dynamic> _sharedFileDetailToJson(SharedFileDetailEntity file) {
  return {
    'fld_project_inpcuh_file_id': file.projectInpuchFileId,
    'fld_type': file.type,
    'fld_file_name': file.fileName,
  };
}
