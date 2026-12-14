import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../demo.dart';
import '../../ui.dart';
import 'evidence.dart';
import 'tracking_screen.dart';

class AppealScreen extends StatefulWidget {
  const AppealScreen(this.fine, {super.key});
  final Fine fine;
  @override
  State<AppealScreen> createState() => _AppealState();
}

class _AppealState extends State<AppealScreen> {
  static const reasons = [
    'Je n’étais pas le conducteur',
    'Le véhicule ne m’appartient plus',
    'Erreur sur la plaque ou le lieu',
    'Autre motif',
  ];
  String reason = reasons.first, description = '';
  Uint8List? attachment;
  final form = GlobalKey<FormState>();
  void send() {
    if (widget.fine.status != Status.due || !form.currentState!.validate()) {
      return;
    }
    widget.fine.appeal(reason, description, attachment);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (_) => TrackingScreen(widget.fine)),
    );
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    4,
    'Contester',
    [
      note('Délai de recours à confirmer. Parcours de démonstration.'),
      const Text('Motif de la contestation', style: small),
      for (final r in reasons)
        choice(r, reason, () => setState(() => reason = r)),
      Form(
        key: form,
        child: TextFormField(
          maxLines: 3,
          maxLength: 1500,
          decoration: const InputDecoration(
            labelText: 'Explication',
            hintText: 'Décrivez les faits en quelques phrases…',
          ),
          onChanged: (v) => description = v,
          validator: (v) => v!.trim().isEmpty ? 'Décrivez les faits.' : null,
        ),
      ),
      Evidence((bytes) => attachment = bytes),
    ],
    actions: [PrimaryButton('Déposer la contestation', send)],
  );
}
