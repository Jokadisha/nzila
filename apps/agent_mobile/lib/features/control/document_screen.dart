import 'package:flutter/material.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/features/control/vehicle_screen.dart';

class DocumentScreen extends StatefulWidget {
  const DocumentScreen({super.key});
  @override
  State<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<DocumentScreen> {
  String permit = 'KIN-0045821', status = 'Valide';
  String? result;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Contrôle documentaire', 'E-03', showBack: true),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AgentInput(
            'N° de permis (saisie ou scan)',
            permit,
            (v) => setState(() {
              permit = v;
              result = null;
            }),
          ),
          const SizedBox(height: 12),
          const Text('Résultat du service (simulation)'),
          Wrap(
            spacing: 4,
            children: [
              for (final option in [
                'Valide',
                'Expiré',
                'Suspendu',
                'Indéterminé',
              ])
                ChoiceChip(
                  label: Text(option),
                  selected: status == option,
                  showCheckmark: false,
                  onSelected:
                      (_) => setState(() {
                        status = option;
                        result = null;
                      }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AgentButton(
            'Vérifier le permis',
            () => setState(
              () =>
                  result =
                      permit.trim().isEmpty
                          ? 'Saisissez le numéro de permis.'
                          : 'Résultat simulé pour ${permit.trim()} : $status.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              result ?? 'Aucune vérification effectuée pour l’instant.',
            ),
          ),
          const Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Documents du véhicule', style: heading),
                InfoLine('Carte rose', Text('Présenté')),
                InfoLine('Assurance', Text('Présenté')),
                InfoLine('Contrôle technique', Text('Présenté')),
                InfoLine('Vignette', Text('Présenté')),
              ],
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: AgentButton(
          'Continuer : véhicule',
          () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder:
                  (_) => VehicleScreen(
                    permit: permit.trim(),
                    permitStatus:
                        result == null || permit.trim().isEmpty
                            ? 'Non vérifié'
                            : status,
                  ),
            ),
          ),
        ),
      ),
    ),
  );
}
