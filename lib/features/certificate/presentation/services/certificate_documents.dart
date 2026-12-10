import 'package:dio/dio.dart';
import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

String certificateDocumentUrl(String file) {
  final path = file.trim();
  if (path.isEmpty) return '';
  final uri = Uri.tryParse(path);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return path;
  }
  return '${ApiClient.documentBaseUrl}${path.replaceFirst(RegExp(r'^/+'), '')}';
}

Future<List<XFile>> downloadCertificateDocuments(
  Iterable<CertificateEntity> certificates,
) async {
  final directory = await getTemporaryDirectory();
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
  final files = <XFile>[];
  try {
    for (final certificate in certificates) {
      final url = certificateDocumentUrl(certificate.certificateFile);
      if (url.isEmpty) {
        throw StateError('A selected certificate has no document.');
      }
      final segments = Uri.parse(url).pathSegments;
      final name = segments.isEmpty ? 'document' : segments.last;
      final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path =
          '${directory.path}/certificate_${DateTime.now().microsecondsSinceEpoch}_${files.length}_$safeName';
      await dio.download(url, path);
      files.add(XFile(path));
    }
    return files;
  } finally {
    dio.close();
  }
}
