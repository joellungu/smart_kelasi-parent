import 'package:flutter_test/flutter_test.dart';
import 'package:smart_keslassi_parent/utils/environnement.dart';
import 'package:smart_keslassi_parent/utils/requete.dart';

const _production = 'https://smartkelasi-7109ee9b9b9b.herokuapp.com';
const _recette = 'https://smartkelasi-recette-c129066044ea.herokuapp.com';

void main() {
  test('chaque environnement garde son serveur', () {
    expect(
      EnvironnementParent.resoudreUrl(recette: false, url: _production),
      '$_production/',
    );
    expect(
      EnvironnementParent.resoudreUrl(recette: true, url: ' $_recette/ '),
      '$_recette/',
    );
  });

  test('un mélange entre recette et production est refusé', () {
    expect(
      () => EnvironnementParent.resoudreUrl(recette: true, url: _production),
      throwsStateError,
    );
    expect(
      () => EnvironnementParent.resoudreUrl(recette: false, url: _recette),
      throwsStateError,
    );
  });

  // Ce test vaut pour les deux modes : lancé avec les options de recette, il
  // vérifie que tous les appels partent vers la recette et dans sa boîte.
  test('la version compilée utilise une seule adresse et sa propre boîte', () {
    final attendu =
        EnvironnementParent.estRecette ? '$_recette/' : '$_production/';
    final requete = Requete();

    expect(EnvironnementParent.urlServeur, attendu);
    expect(requete.url, attendu);
    expect(requete.urlEPST, attendu);
    expect(Requete.urlSt, attendu);
    expect(
      EnvironnementParent.boite,
      EnvironnementParent.estRecette
          ? 'SmartKelasiParentRecette'
          : 'GetStorage',
    );
  });
}
