import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/finance_parent_service.dart';
import 'package:smart_keslassi_parent/utils/environnement.dart';

class PaiementFraisSheet extends StatefulWidget {
  const PaiementFraisSheet({
    super.key,
    required this.eleve,
    required this.anneescolaire,
    required this.frais,
    required this.statutEcole,
    this.onPaiementInitie,
  });

  final Map eleve;
  final String anneescolaire;
  final Map<String, dynamic> frais;
  final StatutFinanceEcole statutEcole;
  final VoidCallback? onPaiementInitie;

  @override
  State<PaiementFraisSheet> createState() => _PaiementFraisSheetState();
}

class _PaiementFraisSheetState extends State<PaiementFraisSheet> {
  final FinanceParentService _service = FinanceParentService();
  final TextEditingController _telephone = TextEditingController();
  String? _moyen;
  int _optionMontant = 0;
  bool _envoi = false;
  String? _erreur;
  Map<String, dynamic>? _resultat;
  late List<double> _tranches;

  double get _montantTotal =>
      double.tryParse('${widget.frais['montant'] ?? ''}'.replaceAll(',', '.')) ??
      0;

  String get _devise => '${widget.frais['devise'] ?? 'USD'}';

  @override
  void initState() {
    super.initState();
    _tranches = _lireTranches(widget.frais['tranches']);
    if (widget.statutEcole.mobileMoney && !widget.statutEcole.carte) {
      _moyen = 'MOBILE_MONEY';
    } else if (widget.statutEcole.carte && !widget.statutEcole.mobileMoney) {
      _moyen = 'CARTE';
    }
    final box = boiteParent();
    final parent = box.read('parent${widget.eleve['numeroIdentifiant']}');
    if (parent is Map) {
      final tel = '${parent['telephone'] ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '');
      if (tel.isNotEmpty) _telephone.text = tel;
    }
  }

  @override
  void dispose() {
    _telephone.dispose();
    super.dispose();
  }

  List<double> _lireTranches(dynamic raw) {
    try {
      final decode = raw is String ? jsonDecode(raw) : raw;
      if (decode is List) {
        return decode
            .map((e) => double.tryParse('$e'.replaceAll(',', '.')))
            .whereType<double>()
            .where((e) => e > 0)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  double get _montantChoisi {
    if (_optionMontant == 0 || _optionMontant > _tranches.length) {
      return _montantTotal;
    }
    return _tranches[_optionMontant - 1];
  }

  Future<void> _payer() async {
    setState(() {
      _erreur = null;
      _resultat = null;
    });
    if (_moyen == null) {
      setState(() => _erreur = 'Choisissez un moyen de paiement.');
      return;
    }
    var telephone = _telephone.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (telephone.startsWith('00')) telephone = telephone.substring(2);
    if (telephone.startsWith('0') && telephone.length == 10) {
      telephone = '243${telephone.substring(1)}';
    }
    if (telephone.length < 10) {
      setState(
        () => _erreur =
            'Saisissez un numéro de téléphone valide (ex. 0815381693).',
      );
      return;
    }
    if (_montantChoisi <= 0) {
      setState(() => _erreur = 'Le montant du frais est invalide.');
      return;
    }
    setState(() => _envoi = true);
    try {
      final resultat = await _service.initierPaiement(
        cleEcole: '${widget.eleve['cleEcole'] ?? ''}',
        numeroIdentifiant: '${widget.eleve['numeroIdentifiant'] ?? ''}',
        anneescolaire: widget.anneescolaire,
        fraisCle: '${widget.frais['cle'] ?? ''}',
        libelleFrais: '${widget.frais['libelle'] ?? 'Frais scolaires'}',
        montant: _montantChoisi,
        devise: _devise,
        telephone: telephone,
        moyenPaiement: _moyen!,
      );
      if (!mounted) return;
      setState(() {
        _envoi = false;
        _resultat = resultat;
      });
      widget.onPaiementInitie?.call();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _envoi = false;
        _erreur = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultat = _resultat;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.payments_outlined, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payer ${widget.frais['libelle'] ?? 'les frais'}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _envoi ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Élève : ${_nomEleve()} • ${widget.anneescolaire}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              const Divider(height: 24),
              if (resultat != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Paiement initié',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Référence : ${resultat['reference'] ?? ''}\n'
                        'Statut : ${resultat['statut'] ?? 'EN_ATTENTE'}\n'
                        '${resultat['message'] ?? 'Vous recevrez un SMS de confirmation après validation du paiement.'}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Terminer'),
                  ),
                ),
              ] else ...[
                const Text(
                  'Montant à payer',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  value: _optionMontant,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 0,
                      child: Text(
                        'Total : ${_formater(_montantTotal)} $_devise',
                      ),
                    ),
                    for (var i = 0; i < _tranches.length; i++)
                      DropdownMenuItem(
                        value: i + 1,
                        child: Text(
                          'Tranche ${i + 1} : ${_formater(_tranches[i])} $_devise',
                        ),
                      ),
                  ],
                  onChanged: _envoi
                      ? null
                      : (v) => setState(() => _optionMontant = v ?? 0),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Moyen de paiement',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                if (widget.statutEcole.mobileMoney)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: 'MOBILE_MONEY',
                    groupValue: _moyen,
                    onChanged: _envoi
                        ? null
                        : (v) => setState(() => _moyen = v),
                    title: const Text('Mobile money'),
                    subtitle: const Text(
                      'Vous recevrez une demande de paiement sur votre téléphone.',
                    ),
                  ),
                if (widget.statutEcole.carte)
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: 'CARTE',
                    groupValue: _moyen,
                    onChanged: _envoi
                        ? null
                        : (v) => setState(() => _moyen = v),
                    title: const Text('Carte bancaire'),
                    subtitle: const Text(
                      'Visa, MasterCard ou autre carte acceptée par l\'école.',
                    ),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: _telephone,
                  enabled: !_envoi,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone du parent / client',
                    hintText: 'Ex: 0815381693',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Un SMS de confirmation est envoyé à ce numéro après confirmation du paiement par l\'école ou le fournisseur.',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                ),
                if (_erreur != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      _erreur!,
                      style: TextStyle(fontSize: 12, color: Colors.red.shade900),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _envoi ? null : _payer,
                    icon: _envoi
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lock_outline),
                    label: Text(
                      'Payer ${_formater(_montantChoisi)} $_devise',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _nomEleve() {
    final parts = [
      widget.eleve['nom'],
      widget.eleve['postnom'],
      widget.eleve['prenom'],
    ].where((e) => e != null && '$e'.trim().isNotEmpty);
    return parts.isEmpty ? 'Élève' : parts.join(' ');
  }

  static String _formater(double valeur) {
    if (valeur == valeur.roundToDouble()) return valeur.toInt().toString();
    return valeur.toStringAsFixed(2).replaceAll('.', ',');
  }
}
