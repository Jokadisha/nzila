// Afficher les cases indépendantes.
import 'package:flutter/material.dart';
// Charger le barème de l’unité.
import 'package:nzila/data/agent_api.dart';
// Préparer le ticket.
import 'package:nzila/features/notices/notice_preview_screen.dart';
// Manipuler les tarifs en francs entiers.
import 'package:nzila/features/notices/offence.dart';
// Appliquer la palette du POS.
import 'package:nzila/theme/agent_theme.dart';
// Conserver les contrôles visuels du parcours.
import 'package:nzila/widgets/agent_widgets.dart';

// E-07 permet de sélectionner plusieurs codes sur le même avis.
class QualificationScreen extends StatefulWidget {
  // Garder le dossier vérifié et la session.
  const QualificationScreen(this.api, this.record, {super.key});
  // Session du verbalisateur.
  final AgentApi api;
  // Permis et plaque rapprochés.
  final Data record;
  // Gérer les choix de l’agent.
  @override
  // Créer une sélection vide par contrôle.
  State<QualificationScreen> createState() => _QualificationState();
}

// Le brouillon reste local jusqu’à confirmation en E-08.
class _QualificationState extends State<QualificationScreen> {
  // Charger une seule fois le catalogue par consultation.
  late Future<Data> catalog = widget.api.call('offenses');
  // Empêcher la répétition d’une même ligne.
  final selected = <String, Offence>{};
  // Ne jamais préremplir un lieu arbitraire.
  String get place => widget.record['assignment']?['place'] as String? ?? '';
  // Afficher le point précis transmis par le serveur.
  String get detail => widget.record['assignment']?['detail'] as String? ?? '';
  // Combiner les deux champs sans dépasser la limite du serveur.
  String get location => '${place.trim()} · ${detail.trim()}';
  // Conserver le blocage si une seule ligne requiert une autorisation.
  bool get blocked => selected.values.any((item) => item.requiresApproval);
  // Contrôler les champs avant l’aperçu.
  bool get ready =>
      selected.isNotEmpty &&
      place.trim().isNotEmpty &&
      detail.trim().isNotEmpty &&
      location.length <= 160;

  // Ouvrir un instantané indépendant de la sélection.
  void preview() {
    // Conserver l’ordre stable des codes.
    final items =
        selected.values.toList()..sort((a, b) => a.code.compareTo(b.code));
    // Transmettre les données du contrôle au ticket.
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder:
            (_) =>
                NoticePreviewScreen(widget.api, widget.record, items, location),
      ),
    );
  }

  // Dessiner le catalogue sélectionnable.
  @override
  // Recalculer le résumé après chaque choix.
  Widget build(BuildContext context) {
    // Additionner seulement les lignes cochées.
    final total = selected.values.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );
    // Afficher le lieu et les lignes dans la même liste.
    return Scaffold(
      // Identifier l’écran de qualification.
      appBar: const AgentBar('Qualification', 'E-07', showBack: true),
      // Préserver le défilement sur les petits téléphones.
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Rendre le poste visible sans autoriser une modification mobile.
          Panel(
            Column(
              children: [
                // Reprendre la commune de service.
                InfoLine('Lieu', Text(place.isEmpty ? 'Non affecté' : place)),
                // Afficher le carrefour affecté au titulaire du POS.
                InfoLine(
                  'Précision du lieu',
                  Text(detail.isEmpty ? 'Non affecté' : detail),
                ),
              ],
            ),
          ),
          // Éviter l’émission depuis un terminal sans déploiement.
          if (place.trim().isEmpty || detail.trim().isEmpty)
            const AgentNote('Affectation manquante. Contactez le superviseur.'),
          // Signaler la limite avant validation.
          if (location.length > 160)
            const AgentNote('Lieu trop long • 160 caractères maximum.'),
          // Présenter le résumé dynamique.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              '${selected.length} sélection(s) • ${cdf(total)}',
              style: heading,
            ),
          ),
          // Attendre les montants réellement disponibles.
          FutureBuilder<Data>(
            future: catalog,
            builder: (context, snapshot) {
              // Proposer une reprise sans montant de secours.
              if (snapshot.hasError) {
                // Vider la sélection si le barème est rechargé.
                return TextButton(
                  onPressed:
                      () => setState(() {
                        // Ne conserver aucun ancien tarif.
                        selected.clear();
                        // Redemander les données au serveur.
                        catalog = widget.api.call('offenses');
                      }),
                  child: Text('${snapshot.error} • Réessayer'),
                );
              }
              // Signaler la lecture réseau.
              if (!snapshot.hasData) return const LinearProgressIndicator();
              // Transformer chaque ligne du catalogue.
              final items = (snapshot.data!['items'] as List).cast<Data>().map(
                Offence.new,
              );
              // Éviter une liste vide silencieuse.
              if (items.isEmpty) {
                return const AgentNote(
                  'Catalogue vide. Contactez le responsable.',
                );
              }
              // Afficher une case indépendante par infraction.
              return Column(
                children: [
                  // Conserver le code du serveur comme identifiant de ligne.
                  for (final item in items)
                    // Mettre en évidence chaque choix actif.
                    Card(
                      color:
                          selected.containsKey(item.code)
                              ? const Color(0xffe7eff8)
                              : Colors.white,
                      child: CheckboxListTile(
                        // Faciliter la sélection dans les tests et à l’écran.
                        key: ValueKey(item.code),
                        // La sélection dépend du code précis.
                        value: selected.containsKey(item.code),
                        // Aligner toutes les cases sur la gauche.
                        controlAffinity: ListTileControlAffinity.leading,
                        // Afficher le libellé sans troncature.
                        title: Text(item.label),
                        // Associer le prix au bon code.
                        subtitle: Text(
                          '${item.code}   •   ${cdf(item.amount)}',
                          style: mono.copyWith(fontSize: 12),
                        ),
                        // Ne modifier que la ligne touchée.
                        onChanged:
                            (checked) => setState(() {
                              // Ajouter la ligne sans doublon.
                              if (checked == true) {
                                // Conserver le montant affiché.
                                selected[item.code] = item;
                              } else {
                                // Retirer uniquement ce code.
                                selected.remove(item.code);
                              }
                            }),
                      ),
                    ),
                ],
              );
            },
          ),
          // Prévenir l’agent avant l’étape finale.
          if (blocked)
            const AgentNote(
              'INF-003 • Validation d’un officier requise. Émission bloquée pour tout l’avis.',
            ),
        ],
      ),
      // Autoriser l’aperçu même si la validation finale est bloquée.
      bottomNavigationBar: AgentFooter(
        'Aperçu de l’avis',
        ready ? preview : null,
      ),
    );
  }
}
