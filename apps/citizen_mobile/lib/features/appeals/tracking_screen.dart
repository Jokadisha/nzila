import 'package:flutter/material.dart';
import '../../demo.dart';
import '../../theme.dart';
import '../../ui.dart';
import 'evidence.dart';

class TrackingScreen extends StatelessWidget {
  const TrackingScreen(this.fine, {super.key});
  final Fine fine;
  @override
  Widget build(BuildContext context) {
    final recent = fine.submitted != null;
    return PageFrame(
      5,
      'Suivi de contestation',
      [
        card([
          Text(fine.reference, style: mono),
          gap,
          Text('${fine.label} · ${fc(fine.amount)}', style: heading),
          gap,
          tag(recent ? 'Déposée (démo)' : 'En instruction'),
        ]),
        card([
          const Text('Où en est mon dossier', style: heading),
          stage('Contestation déposée', recent ? fine.reason! : '02/11/2026'),
          stage(
            'Recevabilité vérifiée',
            recent ? 'En attente' : '04/11/2026',
            future: recent,
          ),
          stage(
            'En instruction',
            recent ? '' : 'Dossier transmis au service compétent',
            current: !recent,
            future: recent,
          ),
          stage('Décision', 'En attente de décision', future: true),
        ]),
        note('Démonstration locale. Aucun dossier ni SMS transmis.'),
        if (fine.evidence != null)
          const Text('Justificatif conservé pour cette session.'),
      ],
      actions: [Evidence(fine.attach)],
    );
  }
}
