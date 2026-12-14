import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../ui.dart';

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen(
    this.reference,
    this.category,
    this.protected,
    this.details, {
    super.key,
  });
  final String reference, category, details;
  final bool protected;
  @override
  Widget build(BuildContext context) => PageFrame(
    9,
    'Signalement envoyé',
    [
      const Icon(Icons.check_circle, size: 60, color: Color(0xff17744a)),
      const Center(child: Text('Merci pour votre signalement', style: heading)),
      SelectableText('Numéro de suivi $reference (démo)'),
      note(
        '$category · ${protected ? "Identité protégée" : "Identité visible"}\nSimulation locale. Aucun envoi effectué.',
      ),
      ExpansionTile(
        title: const Text('Relire le signalement'),
        children: [Text(details)],
      ),
      card([
        const Text('Prochaines étapes', style: heading),
        stage('Analyse du dossier', '', current: true),
        stage('Examen par le service habilité', '', future: true),
        stage('Décision et notification', '', future: true),
      ]),
    ],
    actions: [PrimaryButton('Retour à l’accueil', () => home(context))],
  );
}
