import 'package:flutter/material.dart';
import '../../ui.dart';
import 'confirmation_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportState();
}

class _ReportState extends State<ReportScreen> {
  final form = GlobalKey<FormState>();
  static const types = [
    'Demande de paiement non autorisé',
    'Irrespect ou propos déplacés',
    'Abus de pouvoir',
    'Autre',
  ];
  String selected = types.first, agent = '', notice = '', description = '';
  bool protect = true, sent = false;
  void submit() {
    if (sent || !form.currentState!.validate()) return;
    sent = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder:
            (_) => ConfirmationScreen(
              'SIG-${DateTime.now().millisecondsSinceEpoch}',
              selected,
              protect,
              [
                agent.trim(),
                notice.trim(),
                description.trim(),
              ].where((s) => s.isNotEmpty).join("\n"),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    8,
    'Signaler un agent',
    [
      note('Signalement confidentiel · simulation locale, sans transmission.'),
      TextField(
        maxLength: 30,
        onChanged: (v) => agent = v,
        decoration: const InputDecoration(
          labelText: 'Matricule de l’agent (si connu)',
          hintText: 'A-0213',
        ),
      ),
      TextField(
        maxLength: 50,
        onChanged: (v) => notice = v,
        decoration: const InputDecoration(
          labelText: 'Référence de la contravention (facultatif)',
          hintText: 'NZ-KIN-2026-000087',
        ),
      ),
      const Text('Type de comportement', style: small),
      for (final t in types)
        choice(t, selected, () => setState(() => selected = t)),
      Form(
        key: form,
        child: TextFormField(
          maxLength: 1500,
          onChanged: (v) => description = v,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Description des faits',
            hintText: 'Date, lieu, ce qui s’est passé…',
          ),
          validator: (v) => v!.trim().isEmpty ? 'Décrivez les faits.' : null,
        ),
      ),
      SwitchListTile(
        value: protect,
        onChanged: (v) => setState(() => protect = v),
        title: const Text('Protéger mon identité'),
        subtitle: const Text('Accès réservé au service habilité'),
      ),
    ],
    actions: [PrimaryButton('Envoyer le signalement', submit)],
  );
}
