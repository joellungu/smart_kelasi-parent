import 'package:flutter/material.dart';
import 'package:smart_keslassi_parent/utils/environnement.dart';

/// Photo d'un élève, servie par le serveur ; une icône tant qu'elle manque.
class PhotoEleve extends StatelessWidget {
  const PhotoEleve(this.matricule, {super.key, this.rayon = 24});

  /// Numéro d'identification de l'élève.
  final Object? matricule;
  final double rayon;

  static String adresse(String matricule) =>
      '${EnvironnementParent.urlServeur}'
      'eleve/${Uri.encodeComponent(matricule)}/download-photo';

  @override
  Widget build(BuildContext context) {
    final icone = CircleAvatar(
      radius: rayon,
      backgroundColor: Colors.blue.shade100,
      child: Icon(
        Icons.school_rounded,
        size: rayon,
        color: Colors.blue.shade700,
      ),
    );
    final numero = '${matricule ?? ''}'.trim();
    if (numero.isEmpty) return icone;
    return ClipOval(
      child: Image.network(
        adresse(numero),
        width: rayon * 2,
        height: rayon * 2,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        frameBuilder:
            (context, image, frame, immediate) =>
                frame == null && !immediate ? icone : image,
        // Pas de photo, ou pas de réseau.
        errorBuilder: (context, error, stackTrace) => icone,
      ),
    );
  }
}
