import 'package:flutter/material.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/finance_parent_service.dart';

class HistoriquePaiementsPage extends StatefulWidget {
  const HistoriquePaiementsPage({
    super.key,
    required this.eleve,
    required this.anneescolaire,
  });

  final Map eleve;
  final String anneescolaire;

  @override
  State<HistoriquePaiementsPage> createState() =>
      _HistoriquePaiementsPageState();
}

class _HistoriquePaiementsPageState extends State<HistoriquePaiementsPage> {
  final FinanceParentService _service = FinanceParentService();
  List<Map<String, dynamic>> _paiements = [];
  bool _chargement = true;
  String? _erreur;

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
    try {
      final paiements = await _service.historique(
        cleEcole: '${widget.eleve['cleEcole'] ?? ''}',
        numeroIdentifiant: '${widget.eleve['numeroIdentifiant'] ?? ''}',
        anneescolaire: widget.anneescolaire,
      );
      if (!mounted) return;
      setState(() {
        _paiements = paiements;
        _chargement = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _erreur = '$error';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des paiements'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _chargement ? null : _charger,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(_erreur!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _charger,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            )
          : _paiements.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 48,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 12),
                    const Text('Aucun paiement de frais enregistré.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _charger,
                      child: const Text('Actualiser'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _paiements.length,
              itemBuilder: (context, index) {
                final paiement = _paiements[index];
                return _cartePaiement(context, paiement);
              },
            ),
    );
  }

  Widget _cartePaiement(BuildContext context, Map<String, dynamic> p) {
    final statut = '${p['status'] ?? 'EN_ATTENTE'}';
    final couleur = _couleurStatut(statut);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: couleur.withValues(alpha: 0.12),
          child: Icon(_iconeStatut(statut), color: couleur),
        ),
        title: Text(
          '${p['typeDescription'] ?? p['description'] ?? 'Frais scolaires'}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              '${_formater(p['amount'])} ${p['currency'] ?? ''} • ${_date(p['date'])}',
            ),
            const SizedBox(height: 2),
            Text(
              'Réf: ${p['reference'] ?? ''}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: couleur.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _libelleStatut(statut),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: couleur,
                ),
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _afficherRecu(context, p),
      ),
    );
  }

  void _afficherRecu(BuildContext context, Map<String, dynamic> p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.receipt_long, color: Colors.blue),
                  SizedBox(width: 8),
                  Text(
                    'Reçu de paiement',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const Divider(height: 24),
              _ligne('Élève', _nomEleve()),
              _ligne('Année scolaire', widget.anneescolaire),
              _ligne(
                'Frais',
                '${p['typeDescription'] ?? p['description'] ?? 'Frais scolaires'}',
              ),
              _ligne('Montant', '${_formater(p['amount'])} ${p['currency'] ?? ''}'),
              _ligne('Moyen', '${p['paymentMethod'] ?? ''}'),
              _ligne('Statut', _libelleStatut('${p['status'] ?? ''}')),
              _ligne('Référence', '${p['reference'] ?? ''}'),
              _ligne('Date', _date(p['date'] ?? p['createdAt'])),
              const SizedBox(height: 10),
              Text(
                _statutMessage('${p['status'] ?? 'EN_ATTENTE'}'),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Fermer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ligne(String label, String valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Text(
              valeur,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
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

  static String _formater(dynamic valeur) {
    final nombre = valeur is num
        ? valeur.toDouble()
        : double.tryParse('${valeur ?? ''}'.replaceAll(',', '.')) ?? 0;
    if (nombre == nombre.roundToDouble()) return nombre.toInt().toString();
    return nombre.toStringAsFixed(2).replaceAll('.', ',');
  }

  static String _date(dynamic valeur) {
    if (valeur == null) return '';
    final date = DateTime.tryParse('$valeur');
    if (date == null) return '$valeur';
    final locale = date.toLocal();
    return '${locale.day.toString().padLeft(2, '0')}/'
        '${locale.month.toString().padLeft(2, '0')}/${locale.year}';
  }

  static String _libelleStatut(String statut) {
    switch (statut.toUpperCase()) {
      case 'REUSSI':
        return 'Payé';
      case 'ECHEC':
        return 'Échoué';
      case 'EN_ATTENTE':
      default:
        return 'En attente';
    }
  }

  static String _statutMessage(String statut) {
    switch (statut.toUpperCase()) {
      case 'REUSSI':
        return 'Paiement confirmé. Le SMS de confirmation a été envoyé au numéro du parent.';
      case 'ECHEC':
        return 'Le paiement n\'a pas abouti. Aucun montant n\'a été prélevé ou le paiement a été remboursé selon le fournisseur.';
      case 'EN_ATTENTE':
      default:
        return 'Paiement en attente de confirmation. Ne payez pas à nouveau avant la réception du SMS ou la mise à jour du statut.';
    }
  }

  static Color _couleurStatut(String statut) {
    switch (statut.toUpperCase()) {
      case 'REUSSI':
        return Colors.green.shade700;
      case 'ECHEC':
        return Colors.red.shade700;
      case 'EN_ATTENTE':
      default:
        return Colors.orange.shade800;
    }
  }

  static IconData _iconeStatut(String statut) {
    switch (statut.toUpperCase()) {
      case 'REUSSI':
        return Icons.check_circle_outline;
      case 'ECHEC':
        return Icons.error_outline;
      case 'EN_ATTENTE':
      default:
        return Icons.hourglass_top;
    }
  }
}
