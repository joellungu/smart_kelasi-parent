import 'package:get/get_connect/connect.dart';
import 'package:smart_keslassi_parent/utils/requete.dart';

class FinanceParentException implements Exception {
  const FinanceParentException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class StatutFinanceEcole {
  const StatutFinanceEcole({
    required this.cleEcole,
    required this.nomEcole,
    required this.actif,
    required this.statut,
    required this.mobileMoney,
    required this.carte,
    required this.paiementEnLigneDisponible,
  });

  final String cleEcole;
  final String nomEcole;
  final bool actif;
  final String statut;
  final bool mobileMoney;
  final bool carte;
  final bool paiementEnLigneDisponible;

  bool get aUnMoyen => mobileMoney || carte;

  factory StatutFinanceEcole.depuisJson(Map<String, dynamic> json) {
    final moyens = json['moyens'] is Map
        ? Map<String, dynamic>.from(json['moyens'] as Map)
        : <String, dynamic>{};
    return StatutFinanceEcole(
      cleEcole: '${json['cleEcole'] ?? ''}',
      nomEcole: '${json['nomEcole'] ?? ''}',
      actif: json['actif'] == true,
      statut: '${json['statut'] ?? ''}',
      mobileMoney: moyens['mobileMoney'] == true,
      carte: moyens['carte'] == true,
      paiementEnLigneDisponible: json['paiementEnLigneDisponible'] == true,
    );
  }
}

class FinanceParentService {
  final Requete _requete = Requete();

  Future<StatutFinanceEcole> statutEcole(String cleEcole) async {
    final reponse = await _get('finance-parent/statut/${Uri.encodeComponent(cleEcole)}');
    final body = reponse.body;
    if (_estSucces(reponse) && body is Map) {
      return StatutFinanceEcole.depuisJson(Map<String, dynamic>.from(body));
    }
    throw _erreur(reponse, 'Statut du paiement numérique indisponible.');
  }

  Future<List<Map<String, dynamic>>> frais({
    required String cleEcole,
    required String classe,
    required String anneescolaire,
  }) async {
    final reponse = await _get(
      'finance-parent/frais/${Uri.encodeComponent(cleEcole)}/'
      '${Uri.encodeComponent(classe)}/${Uri.encodeComponent(anneescolaire)}',
    );
    final body = reponse.body;
    if (_estSucces(reponse) && body is List) {
      return body
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    throw _erreur(reponse, 'Frais scolaires indisponibles.');
  }

  Future<List<Map<String, dynamic>>> historique({
    required String cleEcole,
    required String numeroIdentifiant,
    required String anneescolaire,
  }) async {
    final reponse = await _get(
      'finance-parent/paiements/${Uri.encodeComponent(cleEcole)}/'
      '${Uri.encodeComponent(numeroIdentifiant)}/${Uri.encodeComponent(anneescolaire)}',
    );
    final body = reponse.body;
    if (_estSucces(reponse) && body is List) {
      return body
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    throw _erreur(reponse, 'Historique des paiements indisponible.');
  }

  Future<Map<String, dynamic>> initierPaiement({
    required String cleEcole,
    required String numeroIdentifiant,
    required String anneescolaire,
    required String fraisCle,
    required String libelleFrais,
    required double montant,
    required String devise,
    required String telephone,
    required String moyenPaiement,
  }) async {
    final reponse = await _post('finance-parent/paiement', {
      'cleEcole': cleEcole,
      'numeroIdentifiant': numeroIdentifiant,
      'anneescolaire': anneescolaire,
      'fraisCle': fraisCle,
      'libelleFrais': libelleFrais,
      'montant': montant,
      'devise': devise,
      'telephone': telephone,
      'moyenPaiement': moyenPaiement,
    });
    final body = reponse.body;
    if (_estSucces(reponse) && body is Map) {
      return Map<String, dynamic>.from(body);
    }
    throw _erreur(reponse, 'Le paiement n\'a pas pu être initié.');
  }

  Future<Map<String, dynamic>> statutPaiement(String reference) async {
    final reponse = await _get(
      'finance-parent/paiement/${Uri.encodeComponent(reference)}',
    );
    final body = reponse.body;
    if (_estSucces(reponse) && body is Map) {
      return Map<String, dynamic>.from(body);
    }
    throw _erreur(reponse, 'Statut du paiement indisponible.');
  }

  Future<Response> _get(String chemin) async {
    try {
      return await _requete.getE(chemin);
    } catch (error) {
      throw FinanceParentException(
        'Connexion impossible. Vérifiez votre réseau puis réessayez.',
      );
    }
  }

  Future<Response> _post(String chemin, Map<String, dynamic> body) async {
    try {
      return await _requete.postE(chemin, body);
    } catch (error) {
      throw FinanceParentException(
        'Connexion impossible. Vérifiez votre réseau puis réessayez.',
      );
    }
  }

  static bool _estSucces(Response reponse) {
    final status = reponse.statusCode ?? 0;
    return status >= 200 && status < 300;
  }

  static FinanceParentException _erreur(Response reponse, String defaut) {
    final status = reponse.statusCode;
    final body = reponse.body;
    String? code;
    String? message;
    if (body is Map) {
      code = body['code']?.toString();
      message = (body['error'] ?? body['message'])?.toString();
    } else if (body is String && body.trim().isNotEmpty) {
      message = body.trim();
    }
    if (status == 503) {
      message ??=
          'Le paiement en ligne est en cours de configuration. Aucun montant n\'a été débité.';
    }
    if (status == 403 && code == 'FINANCE_NON_ACTIVEE') {
      message ??= 'Le paiement numérique n\'est pas encore activé pour cette école.';
    }
    return FinanceParentException(
      (message == null || message.trim().isEmpty) ? defaut : message.trim(),
      code: code,
      statusCode: status,
    );
  }
}
