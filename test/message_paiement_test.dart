import 'package:flutter_test/flutter_test.dart';
import 'package:smart_keslassi_parent/utils/message_paiement.dart';

void main() {
  test('jeton expiré : message du serveur, rien à attendre', () {
    final echec = EchecPaiement.depuisReponse(
      502,
      '{"code":"FLEXPAY_JETON_EXPIRE","message":"Accès FlexPay expiré."}',
    );
    expect(echec.message, 'Accès FlexPay expiré.');
    expect(echec.rienADebiter, isTrue);
  });

  test('FlexPay sans réponse : on continue de vérifier', () {
    final echec = EchecPaiement.depuisReponse(
      504,
      '{"code":"FLEXPAY_SANS_REPONSE","message":"Ne payez pas deux fois."}',
    );
    expect(echec.message, 'Ne payez pas deux fois.');
    expect(echec.rienADebiter, isFalse);
  });

  test('refus de FlexPay : sa raison est affichée', () {
    final echec = EchecPaiement.depuisReponse(
      200,
      '{"code":"1","message":"Solde insuffisant"}',
    );
    expect(echec.message, 'Paiement refusé : Solde insuffisant');
    expect(echec.rienADebiter, isTrue);
  });

  test("la page d'erreur de l'hébergeur n'est jamais affichée", () {
    final echec = EchecPaiement.depuisReponse(503, '<!DOCTYPE html><html>');
    expect(echec.message, startsWith('Paiement en attente de confirmation'));
    expect(echec.rienADebiter, isFalse);
  });
}
