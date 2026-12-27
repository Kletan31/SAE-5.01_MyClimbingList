/// Permet de gérer les erreurs venant de l'API.
class ApiException {
  final int? code;
  final String message;
  final Map<String, String> details;

  const ApiException(this.message, {this.code, this.details = const {}});

  @override
  String toString() => message;
}