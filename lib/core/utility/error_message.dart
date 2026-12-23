String displayErrorMessage(Object error) {
  final message = error.toString().replaceFirst(RegExp(r'^(Exception: )+'), '').trim();
  if (RegExp(r'^records? not found[.!]?$', caseSensitive: false).hasMatch(message)) {
    return 'Record Not Found';
  }
  return message;
}
