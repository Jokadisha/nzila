import 'package:flutter/material.dart';
import '../../demo.dart';
import '../../theme.dart';
import '../../ui.dart';
import '../appeals/appeal_screen.dart';
import '../appeals/tracking_screen.dart';
import '../payments/payment_screen.dart';
import '../payments/receipt_screen.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen(this.fine, {super.key});
  final Fine fine;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: fine,
    builder:
        (_, child) => PageFrame(
          3,
          'Contravention',
          [
            card([
              Text(
                fine.reference,
                style: mono.copyWith(color: muted, fontSize: 12),
              ),
              Text(fine.label, style: heading.copyWith(fontSize: 18)),
              Text(
                fc(fine.amount),
                style: heading.copyWith(fontSize: 28, color: navy),
              ),
              tag(fine.status.label),
            ]),
            card([
              const Text('Détails', style: heading),
              line('Date d’émission', fine.date),
              line('Lieu', 'Av. de la Libération, Intendance'),
              line('Véhicule', '2417 BD 01'),
              line('Agent', 'A-0213'),
              line('Échéance', 'À confirmer'),
            ]),
            card([
              const Text('Progression', style: heading),
              stage(
                'Avis émis',
                '${fine.date.split(' ').first} · dossier créé',
              ),
              if (fine.reference.endsWith('087'))
                stage('Notifié par SMS', '03/09/2026 · 15:43'),
              if (fine.status == Status.due) ...[
                stage(
                  'Paiement attendu',
                  'Échéance à confirmer',
                  current: true,
                ),
                stage(
                  'Majoration éventuelle',
                  'Selon les règles officielles validées',
                  future: true,
                ),
              ] else
                stage(
                  fine.status.label,
                  'Dossier de démonstration',
                  current: true,
                ),
            ]),
          ],
          actions: [
            if (fine.status == Status.due) ...[
              PrimaryButton(
                'Payer ${fc(fine.amount)}',
                () => open(context, PaymentScreen(fine)),
              ),
              OutlinedButton(
                onPressed: () => open(context, AppealScreen(fine)),
                child: const Text('Contester'),
              ),
            ],
            if (fine.status == Status.appealed)
              PrimaryButton(
                'Suivre la contestation',
                () => open(context, TrackingScreen(fine)),
              ),
            if (fine.method != null)
              PrimaryButton(
                'Voir le reçu',
                () => open(context, ReceiptScreen(fine)),
              ),
          ],
        ),
  );
}
