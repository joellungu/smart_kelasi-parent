import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';

/// Environnement de l'espace parent, choisi à la compilation avec les mêmes
/// deux options que l'application des écoles :
///
///     --dart-define=SMART_KELASI_ENV=formation
///     --dart-define=SMART_KELASI_SERVER_URL=https://smartkelasi-recette-c129066044ea.herokuapp.com/
///
/// Sans elles, c'est la production.
abstract final class EnvironnementParent {
  static const String _hoteRecette =
      'smartkelasi-recette-c129066044ea.herokuapp.com';

  static const String _environnement = String.fromEnvironment(
    'SMART_KELASI_ENV',
    defaultValue: 'production',
  );

  static const String _urlDemandee = String.fromEnvironment(
    'SMART_KELASI_SERVER_URL',
    defaultValue: 'https://smartkelasi-7109ee9b9b9b.herokuapp.com/',
  );

  static const bool estRecette =
      _environnement == 'formation' || _environnement == 'recette';

  /// Élèves, accords et brouillons de la recette sont rangés à part de ceux de
  /// la production enregistrés sur le même téléphone.
  static const String boite =
      estRecette ? 'SmartKelasiParentRecette' : 'GetStorage';

  static String get urlServeur =>
      resoudreUrl(recette: estRecette, url: _urlDemandee);

  /// Refuse tout mélange : une version de recette ne parle qu'à la recette, et
  /// la production jamais à la recette.
  static String resoudreUrl({required bool recette, required String url}) {
    final valeur = url.trim();
    final versRecette =
        Uri.tryParse(valeur)?.host.toLowerCase() == _hoteRecette;
    if (versRecette != recette) {
      throw StateError(
        recette
            ? 'Configuration incohérente : la version RECETTE doit pointer '
                'vers le serveur smartkelasi-recette (SMART_KELASI_SERVER_URL).'
            : 'Configuration incohérente : le serveur de recette exige '
                'SMART_KELASI_ENV=formation.',
      );
    }
    return valeur.endsWith('/') ? valeur : '$valeur/';
  }

  /// À appeler au démarrage, après `GetStorage.init()`.
  static Future<void> preparerStockage() => GetStorage.init(boite);
}

/// Le stockage de l'espace parent, à utiliser à la place de `GetStorage()`.
GetStorage boiteParent() => GetStorage(EnvironnementParent.boite);

/// Repère permanent d'une version de recette. Absent en production.
class BandeauRecette extends StatelessWidget implements PreferredSizeWidget {
  const BandeauRecette({super.key});

  @override
  Size get preferredSize =>
      Size.fromHeight(EnvironnementParent.estRecette ? 26 : 0);

  @override
  Widget build(BuildContext context) {
    if (!EnvironnementParent.estRecette) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      height: preferredSize.height,
      alignment: Alignment.center,
      color: const Color(0xFFB45309),
      child: const Text(
        'FORMATION / RECETTE · données d’essai',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
