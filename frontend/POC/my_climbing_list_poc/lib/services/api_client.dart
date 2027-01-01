import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:my_climbing_list_poc/services/api_exception.dart';

/// Point d'accès unique à l'API : jeton, renouvellement et erreurs.
class ApiClient {
  static const _baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );
  static const _cleJeton = 'jeton';
  static const _delaiMax = Duration(seconds: 15);

  final http.Client _http;
  final FlutterSecureStorage _stockage;
  String? _jeton;

  /// Appelé quand l'API refuse le jeton courant.
  void Function()? onSessionExpiree;

  ApiClient(this._http, this._stockage);

  bool get aUnJeton => _jeton != null;

  Future<void> chargerJeton() async =>
      _jeton = await _stockage.read(key: _cleJeton);

  Future<void> definirJeton(String jeton) async {
    _jeton = jeton;
    await _stockage.write(key: _cleJeton, value: jeton);
  }

  Future<void> effacerJeton() async {
    _jeton = null;
    await _stockage.delete(key: _cleJeton);
  }

  Future<dynamic> get(String chemin, {Map<String, String>? filtres}) async {
    final reponse = await _envoyer('GET', chemin, filtres: filtres);
    return _lireJson(reponse);
  }

  
  Future<String> getTexte(String chemin) async {
    final reponse = await _envoyer('GET', chemin);
    return utf8.decode(reponse.bodyBytes);
  }

  Future<dynamic> post(String chemin, Object corps,
      {bool avecJeton = true}) async {
    final reponse =
        await _envoyer('POST', chemin, corps: corps, avecJeton: avecJeton);
    return _lireJson(reponse);
  }

  Future<dynamic> put(String chemin, [Object? corps]) async {
    final reponse = await _envoyer('PUT', chemin, corps: corps);
    return _lireJson(reponse);
  }

  Future<dynamic> patch(String chemin, Object corps) async {
    final reponse = await _envoyer('PATCH', chemin, corps: corps);
    return _lireJson(reponse);
  }

  Future<void> delete(String chemin) => _envoyer('DELETE', chemin);

  Future<http.Response> _envoyer(
    String methode,
    String chemin, {
    Map<String, String>? filtres,
    Object? corps,
    bool avecJeton = true,
  }) async {
    final jeton = avecJeton ? _jeton : null;
    final uri = Uri.parse('$_baseUrl$chemin').replace(queryParameters: filtres);
    final requete = http.Request(methode, uri)
      ..headers['Accept'] = 'application/json';
    if (jeton != null) requete.headers['Authorization'] = 'Bearer $jeton';
    if (corps != null) {
      requete.headers['Content-Type'] = 'application/json';
      requete.body = jsonEncode(corps);
    }

    final http.Response reponse;
    try {
      reponse = await _http
          .send(requete)
          .then(http.Response.fromStream)
          .timeout(_delaiMax);
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      throw const ApiException('Impossible de joindre le serveur.');
    } on IOException {
      throw const ApiException('Impossible de joindre le serveur.');
    }

    // Si le jeton a changé pendant l'appel (déconnexion, renouvellement par
    // une requête parallèle), cette réponse ne doit pas toucher à la session.
    final jetonInchange = jeton != null && jeton == _jeton;

    if (reponse.statusCode >= 400) {
      if (reponse.statusCode == 401 && jetonInchange) {
        await effacerJeton();
        onSessionExpiree?.call();
      }
      throw _erreur(reponse);
    }

    final nouveauJeton = reponse.headers['x-token'];
    if (nouveauJeton != null && jetonInchange) {
      await definirJeton(nouveauJeton);
    }

    return reponse;
  }

  // null pour une réponse sans contenu (204)
  dynamic _lireJson(http.Response reponse) {
    if (reponse.bodyBytes.isEmpty) return null;
    return jsonDecode(utf8.decode(reponse.bodyBytes));
  }

  ApiException _erreur(http.Response reponse) {
    Object? json;
    try {
      json = jsonDecode(utf8.decode(reponse.bodyBytes));
    } on FormatException {
      json = null;
    }
    final corps = json is Map ? json : const {};
    final details = corps['details'];
    // Les erreurs 401 utilisent "message", toutes les autres "erreur".
    final message = corps['erreur'] ?? corps['message'] ?? 'Erreur du serveur.';
    return ApiException(
      '$message',
      code: reponse.statusCode,
      details: details is Map
          ? details.map((cle, valeur) => MapEntry('$cle', '$valeur'))
          : const {},
    );
  }
}
