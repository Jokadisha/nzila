import 'package:flutter/material.dart';
import '../../demo.dart';
import '../../theme.dart';
import '../../ui.dart';
import 'receipt_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen(this.fine, {super.key});
  final Fine fine;
  @override
  State<PaymentScreen> createState() => _PaymentState();
}

class _PaymentState extends State<PaymentScreen> {
  static const methods = {
    'Mobile money': 'Airtel Money, M-Pesa, Orange Money',
    'Carte bancaire': 'Visa, Mastercard',
    'Agence bancaire': 'Régler au guichet',
  };
  String selected = methods.keys.first;
  void confirm() {
    if (widget.fine.status != Status.due) return;
    widget.fine.simulatePayment(selected);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => ReceiptScreen(widget.fine)),
    );
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    6,
    'Paiement',
    [
      card([
        Text(widget.fine.reference, style: mono),
        line('Contravention', fc(widget.fine.amount)),
        line('Frais simulés', fc(1000)),
        InfoLine(
          'Total',
          Text(
            fc(widget.fine.total),
            style: heading.copyWith(fontSize: 20, color: navy),
          ),
        ),
      ]),
      const Text('Mode de paiement (démo)', style: small),
      for (final e in methods.entries)
        choice(
          e.key,
          selected,
          () => setState(() => selected = e.key),
          subtitle: e.value,
        ),
      if (selected == 'Mobile money')
        const InputDecorator(
          decoration: InputDecoration(labelText: 'Numéro de téléphone'),
          child: Text('+243 81•• ••• 42', style: mono),
        ),
      note('Simulation locale. Aucun débit réel.'),
    ],
    actions: [PrimaryButton('Payer ${fc(widget.fine.total)}', confirm)],
  );
}
