import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../demo.dart';
import '../../theme.dart';
import '../../ui.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen(this.fine, {super.key});
  final Fine fine;
  @override
  Widget build(BuildContext context) {
    final reference =
        'PAY-${fine.submitted!.millisecondsSinceEpoch.toRadixString(36).toUpperCase()}';
    return PageFrame(
      7,
      'Paiement confirmé',
      [
        const Icon(Icons.check_circle, color: Color(0xff17744a), size: 60),
        const Center(child: Text('Paiement confirmé (démo)', style: heading)),
        note('Simulation de rapprochement. Aucun règlement réel.'),
        card([
          const Text('Reçu', style: heading),
          line('Montant payé', fc(fine.total)),
          line('Référence', reference),
          line(
            'Date',
            MaterialLocalizations.of(context).formatShortDate(fine.submitted!),
          ),
          line('Mode', fine.method!),
        ]),
      ],
      actions: [
        PrimaryButton('Copier la référence', () async {
          await Clipboard.setData(ClipboardData(text: reference));
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Référence copiée')));
          }
        }),
        OutlinedButton(
          onPressed: () => home(context),
          child: const Text('Retour à l’accueil'),
        ),
      ],
    );
  }
}
