// Afficher le dossier renvoyé.
import 'package:flutter/material.dart';
// Utiliser la session et les données vérifiées.
import 'package:nzila/data/agent_api.dart';
// Consulter les antécédents du même couple.
import 'package:nzila/features/history/history_screen.dart';
// Conserver la présentation NZILA.
import 'package:nzila/widgets/agent_widgets.dart';

// E-05 évite de présenter une identité inventée.
class DriverScreen extends StatelessWidget {
  // Recevoir uniquement le résultat de contrôle.
  const DriverScreen(this.api, this.record, {super.key});
  // Client actif.
  final AgentApi api;
  // Réponse limitée à l’unité.
  final Data record;
  // Construire la fiche.
  @override
  // Afficher les seules informations connues.
  Widget build(BuildContext context) => Scaffold(
    // Conserver le code de la maquette.
    appBar: const AgentBar('Fiche conducteur', 'E-05', showBack: true),
    // Réunir les documents enregistrés.
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Montrer la source du contrôle.
        Panel(
          Column(
            children: [
              // Confirmer uniquement le rapprochement en base de test.
              const BadgeText('Documents associés en base de test'),
              // Afficher le permis conservé comme chaîne.
              InfoLine('Permis', Text(record['license'] as String)),
              // Afficher la plaque de ce dossier.
              InfoLine('Plaque', Text(record['plate'] as String)),
              // Compter les avis et non les lignes tarifaires.
              InfoLine('Avis antérieurs', Text('${record['previous']}')),
            ],
          ),
        ),
      ],
    ),
    // Garder le dossier actif pour E-06.
    bottomNavigationBar: AgentFooter(
      'Voir les antécédents',
      () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => HistoryScreen(api, record)),
      ),
    ),
  );
}
