class ApiException implements Exception {
  const ApiException(this.message, {this.status, this.fields = const {}});
  final String message;
  final int? status;
  final Map<String, String> fields;
  bool get rejected => status == 401 || status == 403;
}
