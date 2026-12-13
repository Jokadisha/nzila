import 'package:flutter/material.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/features/history/history_screen.dart';

class DriverScreen extends StatelessWidget {
  const DriverScreen({required this.permit, required this.status, super.key});
  final String permit, status;
  @override
  Widget build(BuildContext context) {
    final known = permit.toUpperCase() == 'KIN-0045821';
    return Scaffold(
      appBar: const AgentBar('Fiche conducteur', 'E-05', showBack: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    known ? 'Jean-Claude Mukendi' : 'Conducteur non identifié',
                    style: heading.copyWith(fontSize: 18),
                  ),
                  InfoLine(
                    'Permis',
                    Text(
                      permit.isEmpty ? 'Non renseigné' : permit,
                      style: mono,
                    ),
                  ),
                  InfoLine(
                    'Statut du permis',
                    BadgeText(status, warning: status != 'Valide'),
                  ),
                  InfoLine(
                    'Coordonnées',
                    Text(
                      known ? '+243 81•• ••• 42' : 'Indisponibles',
                      style: mono,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const AgentNote(
              'Coordonnées masquées : données limitées au besoin opérationnel.',
            ),
          ],
        ),
      ),
      bottomNavigationBar: AgentFooter(
        'Voir les antécédents',
        () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder:
                (_) => HistoryScreen(
                  knownDriver: known,
                  verified: status != 'Non vérifié',
                ),
          ),
        ),
      ),
    );
  }
}
