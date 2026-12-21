// Présenter les avis page par page.
import 'package:flutter/material.dart';
// Conserver le contexte POS.
import 'package:nzila/data/agent_api.dart';
// Formater les montants.
import 'package:nzila/features/notices/offence.dart';
// Ouvrir la sélection des infractions.
import 'package:nzila/features/notices/qualification_screen.dart';
// Utiliser la même heure que le ticket.
import 'package:nzila/features/notices/ticket.dart';
// Réutiliser les composants agent.
import 'package:nzila/widgets/agent_widgets.dart';

// E-06 affiche aussi les avis antérieurs aux dix plus récents.
class HistoryScreen extends StatefulWidget {
  // Recevoir la première page en provenance du contrôle.
  const HistoryScreen(this.api, this.record, {super.key});
  // Authentifier chaque lecture suivante.
  final AgentApi api;
  // Garder la paire de documents sélectionnée.
  final Data record;
  // Mémoriser la page affichée.
  @override
  // Isoler la pagination de chaque contrôle.
  State<HistoryScreen> createState() => _HistoryState();
}

// Limiter la mémoire du terminal à une page.
class _HistoryState extends State<HistoryScreen> {
  // Réutiliser la page initiale.
  late Data record = widget.record;
  // Compter à partir de la première page.
  int page = 1;
  // Éviter deux chargements concurrents.
  bool busy = false;
  // Afficher une erreur sans perdre la page précédente.
  String? error;
  // Recontrôler l’affectation de l’agent à chaque lecture.
  Future<void> load(int target) async {
    // Bloquer les boutons pendant le chargement.
    setState(() {
      busy = true;
      error = null;
    });
    // Conserver les identifiants dans le corps JSON.
    try {
      // Charger uniquement les avis du couple vérifié.
      final result = await widget.api.call(
        'controls',
        body: {
          'license': record['license'],
          'plate': record['plate'],
          'page': target,
        },
      );
      // Mettre à jour le lieu et la page ensemble.
      if (mounted) {
        setState(() {
          record = result;
          page = target;
        });
      }
    } on ApiFailure catch (e) {
      // Permettre une nouvelle tentative.
      if (mounted) {
        setState(() => error = e.message);
      }
    } finally {
      // Rétablir les commandes.
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  // Afficher les avis par date décroissante.
  @override
  // Présenter les lignes détaillées et le règlement.
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Antécédents', 'E-06', showBack: true),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Rappeler le volume total.
        AgentNote("${record['previous']} avis • page $page"),
        // Distinguer une réponse vide d’un échec de lecture.
        if (error != null) AgentNote(error!),
        // Indiquer la progression.
        if (busy) const LinearProgressIndicator(),
        // Présenter une carte par avis.
        for (final row in (record['history'] as List).cast<Data>())
          Card(
            child: ListTile(
              title: Text(
                "Avis n° ${row['ticket_no']} • ${cdf(row['total'] as int)}",
              ),
              // Conserver les prix de chaque ligne au moment de l’émission.
              subtitle: Text(
                [
                  localDate(row['created_at'] as String),
                  if (row['location'] != null) row['location'],
                  for (final item in row['items'] as List)
                    "${item['label']} · ${cdf(item['amount'] as int)}",
                  row['paid'] == true ? 'Réglé · test' : 'Impayé',
                ].join('\n'),
              ),
            ),
          ),
        // Ne proposer que des pages accessibles.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: busy || page == 1 ? null : () => load(page - 1),
              child: const Text('Précédent'),
            ),
            TextButton(
              onPressed:
                  busy || page * 10 >= (record['previous'] as int)
                      ? null
                      : () => load(page + 1),
              child: const Text('Suivant'),
            ),
          ],
        ),
      ],
    ),
    // Conserver les documents et le déploiement lors de la qualification.
    bottomNavigationBar: AgentFooter(
      'Qualifier les infractions',
      busy
          ? null
          : () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => QualificationScreen(widget.api, record),
            ),
          ),
    ),
  );
}
