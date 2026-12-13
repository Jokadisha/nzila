import 'package:nzila/features/history/history_screen.dart';
import 'package:flutter/material.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/features/control/document_screen.dart';
import 'package:nzila/features/control/vehicle_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  static const modules = [
    (
      'Nouvelle verbalisation',
      'Contrôle, qualification, avis',
      DocumentScreen(),
    ),
    ('Rechercher un véhicule', 'Par plaque d’immatriculation', VehicleScreen()),
    ('Antécédents', 'Conducteur et véhicule', HistoryScreen()),
    ('Synchronisation', '3 dossiers à envoyer au serveur', null),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Accueil agent', 'E-02'),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bonjour Rachel', style: heading.copyWith(fontSize: 18)),
                  const Text(
                    'Gombe-Centre · POS-0427',
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
                ],
              ),
              const BadgeText('1 en attente de sync', warning: true),
            ],
          ),
          for (final (title, description, screen) in modules)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(color: edge),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    if (screen != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(builder: (_) => screen),
                      );
                      return;
                    }
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            '$title · Module prévu dans une prochaine version.',
                          ),
                        ),
                      );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xfff2b705),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: heading),
                              Text(
                                description,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Incidents du jour', style: heading),
                InfoLine('Imprimante POS', BadgeText('OK')),
                InfoLine(
                  'Registre véhicules',
                  BadgeText('Dégradé', warning: true),
                ),
                InfoLine('Vérification permis', BadgeText('OK')),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
