import 'dart:convert';

/// Ce qu'il faut dire au parent quand un paiement n'aboutit pas.
class EchecPaiement {
  const EchecPaiement(this.message, {required this.rienADebiter});

  final String message;

  /// Vrai quand aucun débit n'est possible : inutile d'attendre une confirmation.
  final bool rienADebiter;

  /// [statut] et [corps] sont ceux de la réponse de `paiement/paie`.
  factory EchecPaiement.depuisReponse(int statut, String corps) {
    Map<dynamic, dynamic> json = const {};
    try {
      final decode = jsonDecode(corps);
      if (decode is Map) json = decode;
    } catch (_) {
      // Page d'erreur de l'hébergeur : elle ne s'affiche jamais.
    }
    final code = '${json['code'] ?? ''}';
    final message = '${json['message'] ?? ''}'.trim();

    // Échec expliqué par notre serveur.
    if (code.startsWith('FLEXPAY_') && message.isNotEmpty) {
      return EchecPaiement(
        message,
        rienADebiter: code != 'FLEXPAY_SANS_REPONSE',
      );
    }
    // Refus annoncé par FlexPay.
    if ((statut == 200 || statut == 201) && code.isNotEmpty && code != '0') {
      return EchecPaiement(
        message.isNotEmpty
            ? 'Paiement refusé : $message'
            : "Un problème est survenu lors du paiement le code d'erreur est: $code",
        rienADebiter: true,
      );
    }
    // 503/504 : le serveur a mis trop de temps à répondre, mais le paiement a
    // pu être validé sur le téléphone.
    if (statut == 503 || statut == 504) {
      return const EchecPaiement(
        'Paiement en attente de confirmation. Ne payez pas à nouveau tout de suite.',
        rienADebiter: false,
      );
    }
    return EchecPaiement(
      "Un problème est survenu lors du paiement le code d'erreur est: $statut",
      rienADebiter: false,
    );
  }
}
