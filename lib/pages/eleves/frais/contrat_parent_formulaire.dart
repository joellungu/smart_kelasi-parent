import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/contrat_parent_service.dart';
import 'package:smart_keslassi_parent/pages/eleves/frais/contrat_parent_texte.dart';

/// Formulaire que le parent remplit et accepte avant d'accéder aux paiements.
class ContratParentFormulaire extends StatefulWidget {
  const ContratParentFormulaire({
    super.key,
    required this.eleve,
    required this.anneescolaire,
    required this.service,
    required this.onAccepte,
    this.nomEcole = '',
    this.autresEleves = const [],
  });

  final Map eleve;
  final String anneescolaire;
  final String nomEcole;

  /// Autres enfants suivis sur ce téléphone, dans la même école et la même année.
  final List<Map> autresEleves;
  final ContratParentService service;
  final VoidCallback onAccepte;

  @override
  State<ContratParentFormulaire> createState() =>
      _ContratParentFormulaireState();
}

class _ContratParentFormulaireState extends State<ContratParentFormulaire> {
  final _formulaire = GlobalKey<FormState>();
  final _etablissement = TextEditingController();
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  final _email = TextEditingController();

  late final EleveConcerne _eleve = EleveConcerne.depuis(widget.eleve);
  final Set<String> _autresChoisis = {};

  String? _lien;
  bool _activation = false;
  bool _notifications = false;
  bool _conditions = false;
  bool _envoi = false;
  String? _erreur;

  String get _cleEcole => '${widget.eleve['cleEcole'] ?? ''}'.trim();

  @override
  void initState() {
    super.initState();
    _etablissement.text = widget.nomEcole;
    _prefill();
  }

  @override
  void didUpdateWidget(ContratParentFormulaire ancien) {
    super.didUpdateWidget(ancien);
    if (_etablissement.text.isEmpty) _etablissement.text = widget.nomEcole;
  }

  @override
  void dispose() {
    for (final c in [_etablissement, _nom, _telephone, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  /// La saisie précédente prime, sinon le responsable connu de l'école.
  Future<void> _prefill() async {
    final brouillon = widget.service.brouillon(_eleve.numeroIdentifiant);
    final responsable = await widget.service.responsable(
      _eleve.numeroIdentifiant,
    );
    if (!mounted) return;
    String lire(Map source, String cle) => '${source[cle] ?? ''}'.trim();
    void remplir(TextEditingController champ, String cle, String defaut) {
      if (champ.text.isNotEmpty) return;
      final ancien = lire(brouillon, cle);
      champ.text = ancien.isNotEmpty ? ancien : defaut;
    }

    setState(() {
      remplir(_etablissement, 'etablissement', widget.nomEcole);
      remplir(
        _nom,
        'nomParent',
        [
          lire(responsable, 'nom'),
          lire(responsable, 'postnom'),
          lire(responsable, 'prenom'),
        ].where((v) => v.isNotEmpty).join(' '),
      );
      remplir(_telephone, 'telephone', lire(responsable, 'telephone1'));
      remplir(_email, 'email', lire(responsable, 'email'));
      final lienConnu = lire(brouillon, 'lienParente');
      _lien ??=
          lienConnu.isNotEmpty ? lienConnu : _lienDe(lire(responsable, 'role'));
    });
  }

  static String? _lienDe(String role) {
    final r = role.toLowerCase().replaceAll('è', 'e');
    if (r.contains('mere')) return 'MERE';
    if (r.contains('pere')) return 'PERE';
    if (r.contains('tuteur')) return 'TUTEUR';
    return null;
  }

  Future<void> _envoyer() async {
    setState(() => _erreur = null);
    final champsValides = _formulaire.currentState!.validate();
    final String? manque =
        !champsValides
            ? 'Complétez les champs signalés plus haut.'
            : _lien == null
            ? 'Indiquez votre lien de parenté avec l’élève.'
            : !_activation || !_conditions
            ? 'Cochez l’activation du module et l’acceptation des conditions.'
            : null;
    if (manque != null) {
      setState(() => _erreur = manque);
      return;
    }

    final formulaire = FormulaireParent(
      cleEcole: _cleEcole,
      anneescolaire: widget.anneescolaire,
      etablissement: _etablissement.text.trim(),
      nomParent: _nom.text.trim(),
      lienParente: _lien!,
      telephone: _telephone.text.trim(),
      email: _email.text.trim(),
      accepteActivation: _activation,
      accepteNotifications: _notifications,
      accepteConditions: _conditions,
      eleves: [
        _eleve,
        for (final autre in widget.autresEleves.map(EleveConcerne.depuis))
          if (_autresChoisis.contains(autre.numeroIdentifiant)) autre,
      ],
    );
    setState(() => _envoi = true);
    try {
      await widget.service.garderBrouillon(_eleve.numeroIdentifiant, {
        'etablissement': formulaire.etablissement,
        'nomParent': formulaire.nomParent,
        'lienParente': formulaire.lienParente,
        'telephone': formulaire.telephone,
        'email': formulaire.email,
      });
      await widget.service.enregistrer(formulaire);
      if (mounted) widget.onAccepte();
    } catch (error) {
      if (mounted) setState(() => _erreur = '$error');
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  // ── Affichage ─────────────────────────────────────────────────────────────

  Widget _titre(String texte) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(
      texte,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Colors.blue.shade800,
      ),
    ),
  );

  Widget _champ(
    String cle,
    TextEditingController controleur,
    String libelle, {
    TextInputType? clavier,
    String? Function(String)? controle,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextFormField(
      key: Key(cle),
      controller: controleur,
      keyboardType: clavier,
      decoration: InputDecoration(
        labelText: libelle,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: (v) => controle?.call((v ?? '').trim()),
    ),
  );

  static String? _obligatoire(String v) =>
      v.isEmpty ? 'Champ obligatoire' : null;

  Widget _consentement(
    String cle,
    String texte,
    bool valeur,
    ValueChanged<bool> change,
  ) => CheckboxListTile(
    key: Key(cle),
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    value: valeur,
    onChanged: (v) => setState(() => change(v ?? false)),
    title: Text(texte, style: const TextStyle(fontSize: 13)),
  );

  Widget _ligneEleve(EleveConcerne e, {required bool principal}) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: principal || _autresChoisis.contains(e.numeroIdentifiant),
        // L'élève ouvert reste coché, sans être grisé.
        onChanged:
            principal
                ? (_) {}
                : (v) => setState(() {
                  v == true
                      ? _autresChoisis.add(e.numeroIdentifiant)
                      : _autresChoisis.remove(e.numeroIdentifiant);
                }),
        title: Text(e.nom.isEmpty ? e.numeroIdentifiant : e.nom),
        subtitle: Text(
          'Classe : ${e.classe}   •   Matricule : ${e.numeroIdentifiant}',
          style: const TextStyle(fontSize: 12),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const texte = TextStyle(fontSize: 13, height: 1.4);
    return Form(
      key: _formulaire,
      child: SingleChildScrollView(
        // Android dessine l'application sous la barre du téléphone : garder le
        // bouton au-dessus d'elle, avec de la place pour le pouce.
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          64 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              titreContratParent,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(sousTitreContratParent, style: texte),
            const SizedBox(height: 6),
            Text(
              'À remplir et accepter avant d’accéder aux paiements.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 16),
            _champ(
              'etablissement',
              _etablissement,
              'Établissement scolaire',
              controle: _obligatoire,
            ),
            Text('Année scolaire : ${widget.anneescolaire}', style: texte),

            _titre('1. Informations sur le parent / tuteur légal'),
            _champ('nom', _nom, 'Nom complet', controle: _obligatoire),
            const Text('Lien de parenté avec l’élève', style: texte),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final (code, libelle) in const [
                  ('PERE', 'Père'),
                  ('MERE', 'Mère'),
                  ('TUTEUR', 'Tuteur légal'),
                ])
                  ChoiceChip(
                    label: Text(libelle),
                    selected: _lien == code,
                    onSelected: (_) => setState(() => _lien = code),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _champ(
              'telephone',
              _telephone,
              'Numéro de téléphone (lié au compte Educ-APP)',
              clavier: TextInputType.phone,
              controle:
                  (v) =>
                      v.replaceAll(RegExp(r'[^0-9]'), '').length < 9
                          ? 'Numéro de téléphone incomplet'
                          : null,
            ),
            _champ(
              'email',
              _email,
              'Adresse e-mail (facultative)',
              clavier: TextInputType.emailAddress,
              controle:
                  (v) =>
                      v.isNotEmpty && !v.contains('@')
                          ? 'Adresse e-mail invalide'
                          : null,
            ),

            _titre('2. Élève(s) concerné(s)'),
            _ligneEleve(_eleve, principal: true),
            for (final autre in widget.autresEleves.map(EleveConcerne.depuis))
              _ligneEleve(autre, principal: false),

            _titre('3. Objet du formulaire'),
            const Text(objetContratParent, style: texte),
            for (final usage in usagesContratParent)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 6),
                child: Text('•  $usage', style: texte),
              ),

            _titre('4. Engagements et conditions d’utilisation'),
            const Text(introEngagementsContratParent, style: texte),
            for (var i = 0; i < engagementsContratParent.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${i + 1}. ${engagementsContratParent[i].$1} : ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: engagementsContratParent[i].$2),
                    ],
                  ),
                  style: texte,
                ),
              ),

            _titre('5. Consentement et signature'),
            _consentement(
              'accepte-activation',
              consentementActivation,
              _activation,
              (v) => _activation = v,
            ),
            _consentement(
              'accepte-notifications',
              '$consentementNotifications (facultatif)',
              _notifications,
              (v) => _notifications = v,
            ),
            _consentement(
              'accepte-conditions',
              consentementConditions,
              _conditions,
              (v) => _conditions = v,
            ),
            const SizedBox(height: 10),
            Text(
              'Date : ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
              style: texte,
            ),
            const SizedBox(height: 10),
            Text(
              noteContratParent,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _erreur!,
                  style: TextStyle(color: Colors.red.shade900, fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('envoyer-formulaire'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                // Partir du thème : un style neuf perdrait la police de l'application.
                textStyle: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              onPressed: _envoi ? null : _envoyer,
              icon:
                  _envoi
                      ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                      : const Icon(Icons.check),
              label: const Text('Accepter et envoyer'),
            ),
          ],
        ),
      ),
    );
  }
}
