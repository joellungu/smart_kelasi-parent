import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:smart_keslassi_parent/utils/requete.dart';
import 'package:smart_keslassi_parent/utils/environnement.dart';

class PresenceEleve extends StatelessWidget {
  Map eleve;
  String anneescolaire;

  PresenceEleve(this.eleve, this.anneescolaire);

  var box = boiteParent();
  Requete requete = Requete();

  final Map<String, Color> presenceColors = {
    "Présent": Colors.green,
    "Absent": Colors.red,
    "Retard": Colors.orange,
    "Excusé": Colors.blue,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Présence de ${eleve['nom']} ${eleve['postnom']} ${eleve['prenom']}",
        ),
        centerTitle: true,
      ),
      body: FutureBuilder(
        future: getPresences(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Erreur: ${snapshot.error}"));
          }

          List presences = snapshot.data ?? [];

          if (presences.isEmpty) {
            return Center(
              child: Text(
                "Aucune donnée de présence disponible",
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            );
          }

          // Grouper par cours
          Map<String, List<Map>> presencesParCours = {};
          for (var presence in presences) {
            String cours = presence['cours'] ?? "Cours inconnu";
            if (!presencesParCours.containsKey(cours)) {
              presencesParCours[cours] = [];
            }
            presencesParCours[cours]!.add(presence as Map);
          }

          return ListView.builder(
            itemCount: presencesParCours.length,
            padding: const EdgeInsets.all(8),
            itemBuilder: (context, index) {
              String cours = presencesParCours.keys.elementAt(index);
              List<Map> presencesOfCours = presencesParCours[cours]!;

              // Calculer les statistiques
              int presents =
                  presencesOfCours
                      .where((p) => p['present'] == "Présent")
                      .length;
              int absents =
                  presencesOfCours
                      .where((p) => p['present'] == "Absent")
                      .length;
              int retards =
                  presencesOfCours
                      .where((p) => p['present'] == "Retard")
                      .length;
              int excuses =
                  presencesOfCours
                      .where((p) => p['present'] == "Excusé")
                      .length;

              double taux =
                  presencesOfCours.isNotEmpty
                      ? (presents / presencesOfCours.length) * 100
                      : 0;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                child: ExpansionTile(
                  title: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          cours,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: taux >= 80 ? Colors.green : Colors.orange,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "${taux.toStringAsFixed(0)}%",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  children: [
                    // Résumé
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatItem(
                                "Présents",
                                presents,
                                presenceColors["Présent"]!,
                              ),
                              _buildStatItem(
                                "Absents",
                                absents,
                                presenceColors["Absent"]!,
                              ),
                              _buildStatItem(
                                "Retards",
                                retards,
                                presenceColors["Retard"]!,
                              ),
                              _buildStatItem(
                                "Excusés",
                                excuses,
                                presenceColors["Excusé"]!,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Lister les présences
                          SizedBox(
                            height: 200,
                            child: ListView.builder(
                              itemCount: presencesOfCours.length,
                              itemBuilder: (context, idx) {
                                var presence = presencesOfCours[idx];
                                Color color =
                                    presenceColors[presence['present']] ??
                                    Colors.grey;

                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: color,
                                    child: Icon(
                                      _getPresenceIcon(presence['present']),
                                      color: Colors.white,
                                    ),
                                  ),
                                  title: Text(
                                    presence['date'] ?? "Date inconnue",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  trailing: Text(
                                    presence['present'] ?? "N/A",
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  IconData _getPresenceIcon(String? status) {
    switch (status) {
      case "Présent":
        return Icons.check_circle;
      case "Absent":
        return Icons.cancel;
      case "Retard":
        return Icons.schedule;
      case "Excusé":
        return Icons.note;
      default:
        return Icons.help;
    }
  }

  Future<List> getPresences() async {
    try {
      final response = await requete.getE("presenceeleve/${eleve['cle']}");
      if (response.isOk && response.body is List) {
        List presences = response.body as List;
        // Filtrer par année scolaire
        return presences
            .where((p) => p['anneescolaire'] == anneescolaire)
            .toList();
      }
      return [];
    } catch (e) {
      print("Erreur lors du chargement des présences: $e");
      return [];
    }
  }
}
