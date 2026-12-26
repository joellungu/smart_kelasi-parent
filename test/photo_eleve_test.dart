import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_keslassi_parent/utils/photo_eleve.dart';

void main() {
  Future<void> montrer(WidgetTester tester, Object? matricule) =>
      tester.pumpWidget(MaterialApp(home: PhotoEleve(matricule)));

  testWidgets('la photo vient du serveur, une icône la remplace', (
    tester,
  ) async {
    await montrer(tester, 'MAT 1/2');

    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as NetworkImage).url,
      endsWith('/eleve/MAT%201%2F2/download-photo'),
    );
    // Le serveur de test répond toujours en échec : l'icône reste.
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.school_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sans matricule, aucune demande au serveur', (tester) async {
    await montrer(tester, null);

    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.school_rounded), findsOneWidget);
  });
}
