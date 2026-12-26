import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/contrat_parent_formulaire.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/contrat_parent_service.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/finance_parent_service.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/historique_paiements.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/paiement_frais.dart';
import 'package:smart_keslassi_parent/utils/environnement.dart';

class Frais extends StatefulWidget {
  final Map eleve;
  final String anneescolaire;

  const Frais(this.eleve, this.anneescolaire, {super.key});

  @override
  State<Frais> createState() => _FraisState();
}

class _FraisState extends State<Frais> {
  final FinanceParentService _service = FinanceParentService();
  final ContratParentService _contrats = ContratParentService();
  final GetStorage _box = boiteParent();

  /// Le parent doit remplir le formulaire Finance avant tout paiement.
  bool _contratRequis = false;

  bool _chargement = true;
  String? _erreur;
  StatutFinanceEcole? _statut;
  List<Map<String, dynamic>> _frais = [];

  String get _cleEcole => '${widget.eleve['cleEcole'] ?? ''}'.trim();
  String get _classe => '${widget.eleve['classe'] ?? ''}'.trim();
  String get _cleCacheFrais => 'frais$_cleEcole$_classe${widget.anneescolaire}';
  String get _cleCacheStatut => 'statutFinance$_cleEcole';

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    final accepte = await _contrats.estAccepte(
      cleEcole: _cleEcole,
      anneescolaire: widget.anneescolaire,
      numeroIdentifiant: '${widget.eleve['numeroIdentifiant'] ?? ''}'.trim(),
    );
    if (!mounted) return;
    if (!accepte) {
      setState(() {
        _contratRequis = true;
        _statut = _lireCacheStatut();
        _chargement = false;
      });
      // Le nom de l'école préremplit le formulaire quand le serveur répond.
      try {
        final statut = await _service.statutEcole(_cleEcole);
        if (mounted) setState(() => _statut = statut);
      } catch (_) {}
      return;
    }
    _contratRequis = false;
    try {
      final statut = await _service.statutEcole(_cleEcole);
      await _box.write(_cleCacheStatut, _statutVersJson(statut));
      if (!mounted) return;
      if (!statut.actif) {
        setState(() {
          _statut = statut;
          _frais = [];
          _chargement = false;
        });
        return;
      }
      List<Map<String, dynamic>> frais;
      try {
        frais = await _service.frais(
          cleEcole: _cleEcole,
          classe: _classe,
          anneescolaire: widget.anneescolaire,
        );
        await _box.write(_cleCacheFrais, frais);
      } catch (error) {
        final cache = _lireCacheFrais();
        if (cache.isEmpty) rethrow;
        frais = cache;
      }
      if (!mounted) return;
      setState(() {
        _statut = statut;
        _frais = frais;
        _chargement = false;
      });
    } catch (error) {
      // Hors connexion : on garde le dernier statut/frais connu pour cette école.
      final statutCache = _lireCacheStatut();
      final fraisCache = _lireCacheFrais();
      if (!mounted) return;
      setState(() {
        _statut = statutCache;
        _frais = statutCache?.actif == true ? fraisCache : [];
        _erreur = '$error';
        _chargement = false;
      });
    }
  }

  Map<String, dynamic> _statutVersJson(StatutFinanceEcole statut) => {
    'cleEcole': statut.cleEcole,
    'nomEcole': statut.nomEcole,
    'actif': statut.actif,
    'statut': statut.statut,
    'paiementEnLigneDisponible': statut.paiementEnLigneDisponible,
    'moyens': {'mobileMoney': statut.mobileMoney, 'carte': statut.carte},
  };

  StatutFinanceEcole? _lireCacheStatut() {
    final raw = _box.read(_cleCacheStatut);
    if (raw is Map) {
      return StatutFinanceEcole.depuisJson(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  List<Map<String, dynamic>> _lireCacheFrais() {
    final raw = _box.read(_cleCacheFrais);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Future<void> _ouvrirPaiement(Map<String, dynamic> frais) async {
    final statut = _statut;
    if (statut == null || !statut.actif) return;
    if (!statut.paiementEnLigneDisponible) {
      _snack(
        "Le paiement en ligne des frais scolaires est en cours de configuration. "
        "Aucun montant n'a été débité.",
      );
      return;
    }
    if (!statut.aUnMoyen) {
      _snack(
        "Cette école n'a pas encore activé de moyen de paiement numérique.",
      );
      return;
    }
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder:
          (sheetContext) => PaiementFraisSheet(
            eleve: widget.eleve,
            anneescolaire: widget.anneescolaire,
            frais: frais,
            statutEcole: statut,
            onPaiementInitie: () {},
          ),
    );
  }

  void _ouvrirHistorique() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) => HistoriquePaiementsPage(
              eleve: widget.eleve,
              anneescolaire: widget.anneescolaire,
            ),
      ),
    );
  }

  /// Autres enfants de ce téléphone dans la même école et la même année.
  List<Map> _autresEleves() {
    final raw = _box.read('eleves');
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .where(
          (e) =>
              '${e['cleEcole']}' == _cleEcole &&
              '${e['anneescolaire']}' == widget.anneescolaire &&
              e['numeroIdentifiant'] != widget.eleve['numeroIdentifiant'],
        )
        .toList();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Frais scolaires'),
        bottom: const BandeauRecette(),
        actions: [
          if (!_contratRequis) ...[
            IconButton(
              tooltip: 'Historique des paiements',
              onPressed: _ouvrirHistorique,
              icon: const Icon(Icons.receipt_long_outlined),
            ),
            IconButton(
              tooltip: 'Actualiser',
              onPressed: _chargement ? null : _charger,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ],
      ),
      body: _construireCorps(),
    );
  }

  Widget _construireCorps() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_contratRequis) {
      return ContratParentFormulaire(
        eleve: widget.eleve,
        anneescolaire: widget.anneescolaire,
        nomEcole: _statut?.nomEcole ?? '',
        autresEleves: _autresEleves(),
        service: _contrats,
        onAccepte: _charger,
      );
    }
    final statut = _statut;
    if (statut == null || !statut.actif) {
      return _etatNonActive(statut);
    }
    if (_frais.isEmpty) {
      return RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 60),
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            const Text(
              'Aucun frais publié pour cette classe et cette année.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Center(
              child: OutlinedButton(
                onPressed: _charger,
                child: const Text('Actualiser'),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          12,
          12,
          12,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: _frais.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) return _enteteStatut(statut);
          final frais = _frais[index - 1];
          return _carteFrais(frais);
        },
      ),
    );
  }

  Widget _enteteStatut(StatutFinanceEcole statut) {
    return Column(
      children: [
        if (_erreur != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.wifi_off, size: 18, color: Colors.orange),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Mode hors connexion : affichage des dernières données enregistrées.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        if (!statut.paiementEnLigneDisponible)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 18, color: Colors.blue),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Le paiement en ligne des frais est en cours de configuration sur cette école.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _etatNonActive(StatutFinanceEcole? statut) {
    final message =
        _erreur != null
            ? "Impossible de vérifier le paiement numérique pour le moment.\n$_erreur"
            : statut?.statut == 'EN_ATTENTE_FLEXSCHOOL' ||
                statut?.statut == 'ECHEC_FLEXSCHOOL'
            ? "Le module Finance de cette école est en cours d'activation. "
                "Le paiement en ligne sera disponible dès que l'école aura terminé sa validation."
            : "Le paiement numérique n'est pas encore activé pour cette école. "
                "Seules les écoles ayant validé le module Finance peuvent percevoir les frais en ligne.";
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 50),
          Icon(
            Icons.account_balance_outlined,
            size: 64,
            color: Colors.blue.shade300,
          ),
          const SizedBox(height: 14),
          if (statut?.nomEcole != null && statut!.nomEcole.isNotEmpty)
            Text(
              statut.nomEcole,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
          ),
          const SizedBox(height: 18),
          Center(
            child: ElevatedButton.icon(
              onPressed: _charger,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _carteFrais(Map<String, dynamic> item) {
    final statut = _statut;
    final tranches = _lireTranches(item['tranches']);
    final devise = '${item['devise'] ?? ''}';
    final cle = '${item['cle'] ?? ''}';
    final libelle = '${item['libelle'] ?? 'Frais scolaires'}';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      elevation: 2,
      child: ExpansionTile(
        key: Key(cle.isEmpty ? '${item['id']}' : cle),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: Icon(Icons.school_outlined, color: Colors.blue.shade800),
        ),
        title: Text(
          libelle,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          '${item['montant'] ?? ''} $devise',
          style: const TextStyle(fontSize: 14, color: Colors.black87),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoRow('Classe', '${item['classe'] ?? ''}'),
                const Divider(height: 16),
                _buildInfoRow(
                  'Année scolaire',
                  '${item['anneescolaire'] ?? ''}',
                ),
                const Divider(height: 16),
                const Text(
                  'Tranches :',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                if (tranches.isEmpty)
                  Text(
                    'Paiement en une seule fois : ${item['montant'] ?? ''} $devise',
                    style: const TextStyle(fontSize: 13),
                  )
                else
                  for (var i = 0; i < tranches.length; i++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Tranche ${i + 1}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '${tranches[i]} $devise',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed:
                        statut != null &&
                                statut.actif &&
                                statut.paiementEnLigneDisponible &&
                                statut.aUnMoyen
                            ? () => _ouvrirPaiement(item)
                            : null,
                    icon: const Icon(Icons.payment),
                    label: Text(
                      statut != null && statut.paiementEnLigneDisponible
                          ? 'Payer ces frais'
                          : 'Paiement en ligne bientôt disponible',
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Un SMS de confirmation est envoyé au parent après validation du paiement.',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<double> _lireTranches(dynamic raw) {
    try {
      final decode = raw is String ? jsonDecode(raw) : raw;
      if (decode is List) {
        return decode
            .map((e) => double.tryParse('$e'.replaceAll(',', '.')))
            .whereType<double>()
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
