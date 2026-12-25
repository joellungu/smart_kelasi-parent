import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:smart_keslassi_parent/utils/requete.dart';
import 'package:smart_keslassi_parent/utils/environnement.dart';

class ConduiteEleve extends StatelessWidget {
  Map eleve;
  String anneescolaire;

  ConduiteEleve(this.eleve, this.anneescolaire);

  var box = boiteParent();
  Requete requete = Requete();

  final Map<String, Color> conduiteColors = {
    "Excellent": Colors.green,
    "Très bonne": Colors.lightGreen,
    "Assez bonne": Colors.yellow,
    "Moyen": Colors.orange,
    "Médiocre": Colors.red,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Conduite de ${eleve['nom']} ${eleve['postnom']} ${eleve['prenom']}",
        ),
        centerTitle: true,
      ),
      body: FutureBuilder(
        future: getConduites(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Erreur: ${snapshot.error}"));
          }

          List conduites = snapshot.data ?? [];

          if (conduites.isEmpty) {
            return Center(
              child: Text(
                "Aucune donnée de conduite disponible",
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
          }

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.blue.shade50, Colors.white],
              ),
            ),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: conduites.length,
              itemBuilder: (context, index) {
                final item = conduites[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Theme(
                    data: Theme.of(
                      context,
                    ).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: Key(item['id'].toString()),
                      initiallyExpanded: _expandedIndexes.contains(index),
                      onExpansionChanged: (expanded) {
                        // setState(() {
                        //   if (expanded) {
                        //     _expandedIndexes.add(index);
                        //   } else {
                        //     _expandedIndexes.remove(index);
                        //   }
                        // });
                      },
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              _getConduiteColor(
                                item['conduite'],
                              ).withOpacity(0.7),
                              _getConduiteColor(item['conduite']),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            item['cours'][0],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item['cours'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getConduiteColor(
                                item['conduite'],
                              ).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _getConduiteColor(
                                  item['conduite'],
                                ).withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _getConduiteIcon(item['conduite']),
                                  size: 14,
                                  color: _getConduiteColor(item['conduite']),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  item['conduite'],
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _getConduiteColor(item['conduite']),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            '${item['cycle']} • ${item['niveau']}${item['lettre']}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item['idPeriode'],
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Section Informations principales
                              _buildSectionTitle('Informations principales'),
                              const SizedBox(height: 8),
                              _buildInfoGrid(item),

                              const SizedBox(height: 20),

                              // Section Période
                              _buildSectionTitle('Période'),
                              const SizedBox(height: 8),
                              _buildPeriodInfo(item),

                              const SizedBox(height: 20),

                              // Section Élève
                              _buildSectionTitle('Élève'),
                              const SizedBox(height: 8),
                              _buildStudentInfo(item),

                              const SizedBox(height: 20),

                              // Section Conduite détaillée
                              _buildSectionTitle('Évaluation'),
                              const SizedBox(height: 8),
                              _buildConduiteDetail(item),

                              const SizedBox(height: 20),

                              // Section Informations système
                              _buildSectionTitle('Informations système'),
                              const SizedBox(height: 8),
                              _buildSystemInfo(item),

                              // Badge de synchronisation
                              if (!item['synced'])
                                Container(
                                  margin: const EdgeInsets.only(top: 16),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.orange.shade200,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.sync_problem,
                                        size: 20,
                                        color: Colors.orange.shade800,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Non synchronisé',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.orange.shade800,
                                              ),
                                            ),
                                            Text(
                                              'Dernière mise à jour: ${_formatDate(item['updatedAt'])}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.orange.shade700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      ElevatedButton(
                                        onPressed: () {
                                          // Action de synchronisation
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: const Text(
                                                'Synchronisation en cours...',
                                              ),
                                              backgroundColor:
                                                  Colors.orange.shade800,
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.orange,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                        ),
                                        child: const Text('Sync'),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<List> getConduites() async {
    try {
      final response = await requete.getE(
        "conduitecours/${eleve['cle']}/${eleve['cleEcole']}/$anneescolaire",
      );
      if (response.isOk) {
        print("response: ${response.statusCode}");
        print("response: ${response.body}");
        List conduites = response.body as List;
        // Filtrer par année scolaire
        return conduites
            .where((c) => c['anneescolaire'] == anneescolaire)
            .toList();
      } else {
        print("response: ${response.statusCode}");
        print("response: ${response.body}");
        return [];
      }
    } catch (e) {
      print("Erreur lors du chargement des conduites: $e");
      return [];
    }
  }

  // Pour gérer l'expansion des items
  final Set<int> _expandedIndexes = {};

  // Couleurs pour les différentes conduites
  Color _getConduiteColor(String conduite) {
    switch (conduite.toLowerCase()) {
      case 'excellent':
        return Colors.green;
      case 'très bien':
        return Colors.blue;
      case 'bien':
        return Colors.lightBlue;
      case 'assez bien':
        return Colors.orange;
      case 'passable':
        return Colors.amber;
      default:
        return Colors.grey;
    }
  }

  IconData _getConduiteIcon(String conduite) {
    switch (conduite.toLowerCase()) {
      case 'excellent':
        return Icons.star;
      case 'très bien':
        return Icons.thumb_up;
      case 'bien':
        return Icons.sentiment_satisfied;
      case 'assez bien':
        return Icons.sentiment_neutral;
      case 'passable':
        return Icons.warning;
      default:
        return Icons.info;
    }
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
      ],
    );
  }

  Widget _buildInfoGrid(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabelValue('Niveau', item['niveau']),
                const SizedBox(height: 8),
                _buildLabelValue('Cycle', item['cycle']),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabelValue('Section', item['section']),
                const SizedBox(height: 8),
                _buildLabelValue(
                  'Classe',
                  '${item['niveau']} ${item['lettre']}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodInfo(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _buildInfoRow('Période', item['idPeriode']),
          const Divider(height: 12),
          _buildInfoRow('Année scolaire', item['anneescolaire']),
        ],
      ),
    );
  }

  Widget _buildStudentInfo(Map<String, dynamic> item) {
    // Extraction du nom de l'élève depuis la clé
    String nomEleve = 'Non disponible';
    if (item['cle'] != null) {
      List<String> parts = item['cle'].split(' ');
      if (parts.length > 3) {
        nomEleve = '${parts[0]} ${parts[1]} ${parts[2]}';
      }
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _buildInfoRow('Nom', nomEleve),
          const Divider(height: 12),
          _buildInfoRow('ID Élève', _shortenId(item['idEleve'])),
        ],
      ),
    );
  }

  Widget _buildConduiteDetail(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _getConduiteColor(item['conduite']).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getConduiteColor(item['conduite']).withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            _getConduiteIcon(item['conduite']),
            size: 32,
            color: _getConduiteColor(item['conduite']),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Conduite: ${item['conduite']}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _getConduiteColor(item['conduite']),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cours: ${item['cours']}',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemInfo(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _buildInfoRow('ID', _shortenId(item['id'].toString())),
          const Divider(height: 12),
          _buildInfoRow('ID Cours', _shortenId(item['idCours'])),
          const Divider(height: 12),
          _buildInfoRow('Mise à jour', _formatDate(item['updatedAt'])),
        ],
      ),
    );
  }

  Widget _buildLabelValue(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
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
    );
  }

  String _shortenId(String id, {int length = 8}) {
    if (id.length <= length) return id;
    return '${id.substring(0, length)}...';
  }

  String _formatDate(String date) {
    try {
      DateTime dateTime = DateTime.parse(date);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute}';
    } catch (e) {
      return date;
    }
  }
}
