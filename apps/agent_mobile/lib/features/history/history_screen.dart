// Présenter les antécédents enregistrés.
import 'package:flutter/material.dart';
// Lire les champs de contrôle.
import 'package:nzila/data/agent_api.dart';
// Formater les montants entiers.
import 'package:nzila/features/notices/offence.dart';
// Charger la qualification suivante.
import 'package:nzila/features/notices/qualification_screen.dart';
// Utiliser la même heure que le ticket.
import 'package:nzila/features/notices/ticket.dart';
// Conserver le thème commun.
import 'package:nzila/widgets/agent_widgets.dart';

// E-06 regroupe les avis du couple vérifié.
class HistoryScreen extends StatelessWidget {
  // Transporter le même contrôle jusqu’à la qualification.
  const HistoryScreen(this.api, this.record, {super.key});
  // Client connecté.
  final AgentApi api;
  // Réponse du serveur.
  final Data record;
  // Afficher les antécédents réels de la base locale.
  @override
  // Limiter la liste aux avis retournés.
  Widget build(BuildContext context) => Scaffold(
    // Repère du parcours.
    appBar: const AgentBar('Antécédents', 'E-06', showBack: true),
    // Présenter chaque avis une seule fois.
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Expliquer la fenêtre de consultation.
        AgentNote('${record['previous']} avis • 10 derniers au maximum'),
        // Lire les lignes obtenues au contrôle.
        for (final row in (record['history'] as List).cast<Data>())
          // Distinguer référence, date et total.
          Card(
            child: ListTile(
              title: Text('Avis n° ${row['ticket_no']}'),
              subtitle: Text(localDate(row['created_at'] as String)),
              trailing: Text(cdf(row['total'] as int)),
            ),
          ),
      ],
    ),
    // Charger le barème uniquement au passage à E-07.
    bottomNavigationBar: AgentFooter(
      'Qualifier les infractions',
      () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => QualificationScreen(api, record),
        ),
      ),
    ),
  );
}
