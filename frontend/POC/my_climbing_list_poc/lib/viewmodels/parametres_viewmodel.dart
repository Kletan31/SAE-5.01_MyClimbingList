import 'package:flutter/foundation.dart';
import 'package:my_climbing_list_poc/models/user_model.dart';
import 'package:my_climbing_list_poc/services/api_events.dart';
import 'package:my_climbing_list_poc/services/api_service.dart';

/// Données personnelles modifiables depuis la page Paramètres.
enum ChampCompte { mail, nomUtilisateur, nom, prenom, genre }

/// Consultation et modification des données personnelles de l'utilisateur.
class ParametresViewModel extends ChangeNotifier {
  final ApiService _api;
  late final void Function() _desabonner;
  bool _disposed = false;

  ParametresViewModel(this._api, ApiEvents events) {
    _desabonner = events.ecouter({Ressource.users}, charger);
  }

  @override
  void dispose() {
    _disposed = true;
    _desabonner();
    super.dispose();
  }

  // état de l'écran
  bool chargement = true;
  bool enregistrement = false;
  String? erreur;
  User? user;

  // valeurs saisies, uniquement pour les champs en cours d'édition
  final Map<ChampCompte, String> _saisie = {};

  Future<void> charger() async {
    try {
      user = await _api.getUser(idUtilisateurCourant);
      erreur = null;
    } catch (e) {
      erreur = e.toString();
    }
    if (_disposed) return;
    chargement = false;
    notifyListeners();
  }

  /// Valeur enregistrée du champ.
  String valeur(ChampCompte champ) => switch (champ) {
        ChampCompte.mail => user!.mail,
        ChampCompte.nomUtilisateur => user!.nomUtilisateur,
        ChampCompte.nom => user!.nom,
        ChampCompte.prenom => user!.prenom,
        ChampCompte.genre => user!.genre,
      };

  /// Valeur en cours de saisie, ou valeur enregistrée hors édition.
  String saisie(ChampCompte champ) => _saisie[champ] ?? valeur(champ);

  bool enEdition(ChampCompte champ) => _saisie.containsKey(champ);

  bool get modifie => _saisie.keys.any((c) => _nettoyee(c) != valeur(c));

  /// Ouvre l'édition du champ, ou la referme en annulant la saisie.
  void basculerEdition(ChampCompte champ) {
    if (enEdition(champ)) {
      _saisie.remove(champ);
    } else {
      _saisie[champ] = valeur(champ);
    }
    notifyListeners();
  }

  void saisir(ChampCompte champ, String valeur) {
    _saisie[champ] = valeur;
    notifyListeners();
  }

  /// Enregistre les champs modifiés. Renvoie le message d'erreur à afficher,
  /// ou null si tout s'est bien passé.
  Future<String?> enregistrer() async {
    final invalide = _valider();
    if (invalide != null) return invalide;

    enregistrement = true;
    notifyListeners();
    try {
      user = await _api.updateUser(user!.copyWith(
        mail: _nettoyee(ChampCompte.mail),
        nomUtilisateur: _nettoyee(ChampCompte.nomUtilisateur),
        nom: _nettoyee(ChampCompte.nom),
        prenom: _nettoyee(ChampCompte.prenom),
        genre: _nettoyee(ChampCompte.genre),
      ));
      _saisie.clear();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Paramètres non enregistrés : $e');
      return "Impossible d'enregistrer les modifications.";
    } finally {
      enregistrement = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> supprimerCompte() => _api.deleteUser(idUtilisateurCourant);

  String _nettoyee(ChampCompte champ) {
    final texte = saisie(champ).trim();
    return champ == ChampCompte.mail ? texte.toLowerCase() : texte;
  }

  // Mêmes règles que le backend (PATCH /me)
  String? _valider() {
    final mail = _nettoyee(ChampCompte.mail);
    if (mail.length > 180 ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      return 'Adresse e-mail invalide.';
    }
    final pseudo = _nettoyee(ChampCompte.nomUtilisateur);
    if (pseudo.length < 3 || pseudo.length > 50) {
      return "Le nom d'utilisateur doit faire entre 3 et 50 caractères.";
    }
    if (!RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(pseudo)) {
      return "Le nom d'utilisateur ne peut contenir que des lettres sans "
          'accent, des chiffres, points, tirets et underscores.';
    }
    if (_nettoyee(ChampCompte.nom).length > 100 ||
        _nettoyee(ChampCompte.prenom).length > 100) {
      return 'Le nom et le prénom sont limités à 100 caractères.';
    }
    return null;
  }
}
