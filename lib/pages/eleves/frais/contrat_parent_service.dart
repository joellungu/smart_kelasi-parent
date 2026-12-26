import 'package:smart_keslassi_parent/pages/eleves/frais/contrat_parent_texte.dart';
import 'package:smart_keslassi_parent/utils/requete.dart';
import 'package:smart_keslassi_parent/utils/environnement.dart';

class ContratParentException implements Exception {
  const ContratParentException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Élève concerné par le formulaire.
class EleveConcerne {
  const EleveConcerne({
    required this.numeroIdentifiant,
    required this.nom,
    required this.classe,
  });

  factory EleveConcerne.depuis(Map eleve) {
    String texte(String cle) => '${eleve[cle] ?? ''}'.trim();
    return EleveConcerne(
      numeroIdentifiant: texte('numeroIdentifiant'),
      nom: [
        texte('nom'),
        texte('postnom'),
        texte('prenom'),
      ].where((v) => v.isNotEmpty).join(' '),
      classe: texte('classe'),
    );
  }

  final String numeroIdentifiant;
  final String nom;
  final String classe;

  Map<String, dynamic> versJson() => {
    'numeroIdentifiant': numeroIdentifiant,
    'nom': nom,
    'classe': classe,
  };
}

/// Ce que le parent a rempli.
class FormulaireParent {
  const FormulaireParent({
    required this.cleEcole,
    required this.anneescolaire,
    required this.etablissement,
    required this.nomParent,
    required this.lienParente,
    required this.telephone,
    required this.email,
    this.faitA = 'Application mobile',
    required this.accepteActivation,
    required this.accepteNotifications,
    required this.accepteConditions,
    required this.eleves,
  });

  final String cleEcole;
  final String anneescolaire;
  final String etablissement;
  final String nomParent;

  /// PERE, MERE ou TUTEUR.
  final String lienParente;
  final String telephone;
  final String email;

  /// Le serveur exige un lieu : la signature se fait dans l'application.
  final String faitA;
  final bool accepteActivation;
  final bool accepteNotifications;
  final bool accepteConditions;
  final List<EleveConcerne> eleves;

  Map<String, dynamic> versJson(DateTime accepteLe) => {
    'cleEcole': cleEcole,
    'anneescolaire': anneescolaire,
    'contratVersion': versionContratParent,
    'etablissement': etablissement,
    'nomParent': nomParent,
    'lienParente': lienParente,
    'telephone': telephone,
    'email': email,
    'faitA': faitA,
    'accepteLe': accepteLe.toUtc().toIso8601String(),
    'accepteActivation': accepteActivation,
    'accepteNotifications': accepteNotifications,
    'accepteConditions': accepteConditions,
    'eleves': [for (final e in eleves) e.versJson()],
  };
}

/// Acceptation du module Finance par le parent. Elle n'est acquise qu'une fois
/// enregistrée sur le serveur ; le téléphone la garde ensuite en mémoire pour
/// les consultations hors connexion.
class ContratParentService {
  final Requete _requete = Requete();

  String _cle(String ecole, String annee, String numero) =>
      'contratParent|$ecole|$annee|$numero|v$versionContratParent';

  Future<bool> estAccepte({
    required String cleEcole,
    required String anneescolaire,
    required String numeroIdentifiant,
  }) async {
    final box = boiteParent();
    final cle = _cle(cleEcole, anneescolaire, numeroIdentifiant);
    if (box.read(cle) != null) return true;
    try {
      final reponse = await _requete.getE(
        'finance-parent/contrat/${Uri.encodeComponent(cleEcole)}/'
        '${Uri.encodeComponent(anneescolaire)}/'
        '${Uri.encodeComponent(numeroIdentifiant)}',
      );
      final body = reponse.body;
      if (reponse.isOk && body is Map && body['accepte'] == true) {
        await box.write(cle, {'accepteLe': body['accepteLe']});
        return true;
      }
    } catch (_) {
      // Sans réponse du serveur, le formulaire est présenté.
    }
    return false;
  }

  Future<void> enregistrer(FormulaireParent formulaire) async {
    final contenu = formulaire.versJson(DateTime.now());
    final dynamic reponse;
    try {
      reponse = await _requete.postE('finance-parent/contrat', contenu);
    } catch (_) {
      throw const ContratParentException(
        'Connexion impossible. Vos informations sont conservées : réessayez.',
      );
    }
    final body = reponse.body;
    if (reponse.isOk && body is Map && body['accepte'] == true) {
      final box = boiteParent();
      for (final e in formulaire.eleves) {
        await box.write(
          _cle(
            formulaire.cleEcole,
            formulaire.anneescolaire,
            e.numeroIdentifiant,
          ),
          contenu,
        );
      }
      return;
    }
    final message =
        body is Map ? '${body['error'] ?? body['message'] ?? ''}'.trim() : '';
    throw ContratParentException(
      message.isNotEmpty
          ? message
          : "L'enregistrement n'est pas encore possible. Vos informations "
              'sont conservées : réessayez plus tard.',
    );
  }

  /// Saisie précédente non envoyée, pour ne pas la faire retaper.
  Map<String, dynamic> brouillon(String numeroIdentifiant) {
    final brut = boiteParent().read('brouillonContratParent$numeroIdentifiant');
    return brut is Map ? Map<String, dynamic>.from(brut) : {};
  }

  Future<void> garderBrouillon(
    String numeroIdentifiant,
    Map<String, dynamic> valeurs,
  ) => boiteParent().write('brouillonContratParent$numeroIdentifiant', valeurs);

  /// Responsable enregistré par l'école, pour préremplir le formulaire.
  Future<Map<String, dynamic>> responsable(String numeroIdentifiant) async {
    final local = boiteParent().read('parent$numeroIdentifiant');
    if (local is Map && local.isNotEmpty) {
      return Map<String, dynamic>.from(local);
    }
    try {
      final reponse = await _requete.getE(
        'responsable/details/$numeroIdentifiant',
      );
      if (reponse.isOk && reponse.body is Map) {
        return Map<String, dynamic>.from(reponse.body as Map);
      }
    } catch (_) {}
    return {};
  }
}
