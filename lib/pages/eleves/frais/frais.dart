import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:smart_keslassi_parent/utils/requete.dart';

class Frais extends StatelessWidget {
  //
  Requete requete = Requete();
  //
  var box = GetStorage();
  //
  Map eleve;
  //
  // Pour gérer l'expansion des items
  final Set<int> _expandedIndexes = {};
  //
  String anneescolaire;
  //
  Frais(this.eleve, this.anneescolaire);
  //
  @override
  Widget build(BuildContext context) {
    //
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder(
        future: getInfosPerso(
          eleve['cleEcole'],
          eleve['classe'],
          anneescolaire,
        ),
        builder: (c, t) {
          if (t.hasData) {
            //
            List diplomes = t.data as List;
            //
            return ListView.builder(
              padding: EdgeInsets.all(12),
              itemCount: diplomes.length,
              itemBuilder: (context, index) {
                //
                Map item = diplomes[index];
                //
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  elevation: 2,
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
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue.shade100,
                        child: Text(
                          item['classe'][0],
                          style: TextStyle(
                            color: Colors.blue.shade800,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        item['classe'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            '${item['montant']} ${item['devise']}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Informations détaillées
                              _buildInfoRow('Libellé', item['libelle']),
                              const Divider(height: 16),
                              _buildInfoRow(
                                'Année scolaire',
                                item['anneescolaire'],
                              ),
                              const Divider(height: 16),

                              // Tranches à payer
                              const Text(
                                'Tranches à payer :',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Liste des tranches
                              ...List.generate(
                                (jsonDecode(item['tranches']) as List).length,
                                (trancheIndex) {
                                  List vs = jsonDecode(item['tranches']);
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Tranche ${trancheIndex + 1}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.shade50,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            '${vs[trancheIndex]} ${item['devise']}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue.shade700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),

                              const Divider(height: 24),

                              // Informations supplémentaires
                              const Text(
                                'Informations supplémentaires :',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildInfoRow('ID', item['id'].toString()),
                              _buildInfoRow(
                                'Clé',
                                item['cle'].substring(0, 8) + '...',
                              ),
                              // _buildInfoRow(
                              //   'Synchronisé',
                              //   item['synced'] ? 'Oui' : 'Non',
                              // ),

                              //if (item['synced'] == false)
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.blue.shade200,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.payment,
                                      size: 16,
                                      color: Colors.blue.shade800,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Payer les frais de votre enfant maintenant',
                                        style: TextStyle(
                                          color: Colors.blue.shade800,
                                          fontSize: 12,
                                        ),
                                      ),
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
            );
          } else if (t.hasError) {
            return Center(child: Text("Erreur: ${t.error}"));
          }
          return Center(
            child: SizedBox(
              height: 30,
              width: 30,
              child: CircularProgressIndicator(),
            ),
          );
        },
      ),
    );
  }

  Widget buildDiplomeCard(Map<String, dynamic> classe, BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: InkWell(
          onTap: () {
            //
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    classe["classe"],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.teal[700],
                    ),
                  ),
                ),
                Expanded(
                  flex: 5,
                  child: Text(
                    "${classe['montant']} ${classe['devise']} ",
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  //
  Future<List> getInfosPerso(
    String cleEcole,
    String classe,
    String anneescolaire,
  ) async {
    //
    print("Data:  $cleEcole -- $classe");
    //
    List cours = [];
    //saisieservice/eleve/$cle/$anneescolaire
    Response response = await requete.getE(
      "fraiscomptableservice/$classe/$cleEcole/$anneescolaire",
    );
    //
    if (response.isOk) {
      //
      print('Succès: ${response.statusCode}');
      print('Succès: ${response.body}');
      //
      //box.write("cours", response.body);
      //
      cours.addAll(response.body);
    } else {
      print('Erreur: ${response.statusCode}');
      print('Erreur: ${response.body}');
    }

    //
    List cs = box.read("diplomes") ?? [];
    if (cours.isNotEmpty) {
      cs = cours;
    }
    //
    //cs.addAll(cours);
    //
    box.write('diplomes', cs);
    return cs;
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
