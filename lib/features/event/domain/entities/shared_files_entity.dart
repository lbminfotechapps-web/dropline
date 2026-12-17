class SharedFilesResponseEntity {
  final bool status;
  final String message;
  final List<SharedFileEntity> result;
  
  const SharedFilesResponseEntity({
    required this.status,
    required this.message,
    required this.result,
  });
}

class SharedFileEntity {
  final String fileShareId;
  final String id;
  final String sharedToUserId;
  final String fileId;
  final String fileType;
  final String date;
  final List<dynamic> notesArray;
  final List<SharedFileDetailEntity> filesArray;

  const SharedFileEntity({
    required this.fileShareId,
    required this.id,
    required this.sharedToUserId,
    required this.fileId,
    required this.fileType,
    required this.date,
    required this.notesArray,
    required this.filesArray,
  });
}

class SharedFileDetailEntity {
  final String projectInpuchFileId;
  final String type;
  final String fileName;

  const SharedFileDetailEntity({
    required this.projectInpuchFileId,
    required this.type,
    required this.fileName,
  });
}