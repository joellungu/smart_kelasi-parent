import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/contrat_parent_formulaire.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/contrat_parent_service.dart';

class _ServiceFactice extends ContratParentService {
  FormulaireParent? envoye;
  String? refus;

  @override
  Map<String, dynamic> brouillon(String numeroIdentifiant) => {};

  @override
  Future<void> garderBrouillon(String numero, Map<String, dynamic> v) async {}

  @override
  Future<Map<String, dynamic>> responsable(String numeroIdentifiant) async => {
    'nom': 'Ilunga',
    'prenom': 'Marie',
    'telephone1': '0815000000',
    'role': 'Mère',
  };

  @override
  Future<void> enregistrer(FormulaireParent formulaire) async {
    if (refus != null) throw ContratParentException(refus!);
    envoye = formulaire;
  }
}

const _eleve = {
  'numeroIdentifiant': 'MAT-001',
  'nom': 'Ilunga',
  'prenom': 'Paul',
  'classe': '1ère Primaire A',
  'cleEcole': 'ecole-a',
};

void main() {
  late _ServiceFactice service;
  var accepte = false;

  Future<void> ouvrir(WidgetTester tester) async {
    service = _ServiceFactice();
    accepte = false;
    await tester.binding.setSurfaceSize(const Size(400, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContratParentFormulaire(
            eleve: _eleve,
            anneescolaire: '2026-2027',
            nomEcole: 'École Test',
            autresEleves: const [
              {
                'numeroIdentifiant': 'MAT-002',
                'nom': 'Ilunga',
                'prenom': 'Sarah',
                'classe': '3ème Primaire B',
              },
            ],
            service: service,
            onAccepte: () => accepte = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// La police de test allonge le formulaire : faire défiler avant de toucher.
  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  Future<void> envoyer(WidgetTester tester) =>
      toucher(tester, find.byKey(const Key('envoyer-formulaire')));

  testWidgets('rien n\'est envoyé sans les deux consentements requis', (
    tester,
  ) async {
    await ouvrir(tester);
    await envoyer(tester);

    expect(find.textContaining('Cochez l’activation'), findsOneWidget);
    expect(service.envoye, isNull);
    expect(accepte, isFalse);
  });

  testWidgets('le formulaire prérempli est envoyé avec les élèves choisis', (
    tester,
  ) async {
    await ouvrir(tester);
    await toucher(tester, find.text('Ilunga Sarah'));
    await toucher(tester, find.byKey(const Key('accepte-activation')));
    await toucher(tester, find.byKey(const Key('accepte-conditions')));
    await envoyer(tester);

    final f = service.envoye!;
    expect(f.nomParent, 'Ilunga Marie');
    expect(f.lienParente, 'MERE');
    expect(f.telephone, '0815000000');
    expect(f.etablissement, 'École Test');
    expect(f.faitA, 'Application mobile');
    expect(find.byKey(const Key('fait-a')), findsNothing);
    expect(f.accepteNotifications, isFalse);
    expect(f.eleves.map((e) => e.numeroIdentifiant), ['MAT-001', 'MAT-002']);
    expect(f.versJson(DateTime.utc(2026, 12, 25))['contratVersion'], 1);
    expect(accepte, isTrue);
  });

  testWidgets('un refus du serveur est affiché et n\'ouvre pas les paiements', (
    tester,
  ) async {
    await ouvrir(tester);
    service.refus = 'Élève introuvable pour cette école et cette année.';
    await toucher(tester, find.byKey(const Key('accepte-activation')));
    await toucher(tester, find.byKey(const Key('accepte-conditions')));
    await envoyer(tester);

    expect(find.textContaining('Élève introuvable'), findsOneWidget);
    expect(accepte, isFalse);
  });

  testWidgets('le bouton reste au-dessus de la barre du téléphone', (
    tester,
  ) async {
    // Téléphone courant avec ses trois boutons de navigation (48 points).
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContratParentFormulaire(
            eleve: const {'nom': 'Test', 'numeroIdentifiant': 'MAT-1'},
            anneescolaire: '2026-2027',
            nomEcole: 'École Test',
            service: _ServiceFactice(),
            onAccepte: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -20000),
    );
    await tester.pumpAndSettle();

    final bouton = tester.getRect(find.byKey(const Key('envoyer-formulaire')));
    expect(bouton.height, greaterThanOrEqualTo(54));
    expect(720 - bouton.bottom, greaterThanOrEqualTo(48 + 48));
  });
}
