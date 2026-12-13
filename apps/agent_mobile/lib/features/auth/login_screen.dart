import 'package:flutter/material.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/features/home/home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  void connect() {
    if (form.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/agent'),
          builder: (_) => const HomeScreen(),
        ),
      );
    }
  }

  Widget field(
    String label,
    String initial,
    String expected, {
    bool numeric = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: edge),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
        const SizedBox(height: 5),
        TextFormField(
          initialValue: initial,
          style: mono.copyWith(fontSize: 15),
          autocorrect: false,
          keyboardType: numeric ? TextInputType.number : TextInputType.text,
          textInputAction:
              numeric ? TextInputAction.done : TextInputAction.next,
          onFieldSubmitted: numeric ? (_) => connect() : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.all(12),
            border: border,
            enabledBorder: border,
          ),
          validator:
              (v) =>
                  (v ?? '').replaceAll(' ', '') == expected
                      ? null
                      : numeric
                      ? 'Code de démonstration incorrect.'
                      : 'Identifiant de démonstration incorrect.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Connexion agent', 'E-01'),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      'NZILA',
                      style: heading.copyWith(fontSize: 28, color: navy),
                    ),
                  ),
                  const Center(
                    child: Text(
                      'Terminal POS-0427 · Unité Gombe-Centre',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ),
                  const SizedBox(height: 20),
                  field('Identifiant professionnel', 'A-0213', 'A-0213'),
                  const SizedBox(height: 12),
                  field(
                    'Code de sécurité (envoyé sur le terminal)',
                    '482 913',
                    '482913',
                    numeric: true,
                  ),
                  const SizedBox(height: 12),
                  const Panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Statut du compte', style: heading),
                        InfoLine('Compte', BadgeText('Actif')),
                        InfoLine('Agent', Text('Rachel Kabamba')),
                        InfoLine('Zone autorisée', Text('Gombe, Lingwala')),
                        InfoLine(
                          'Version',
                          Text('NZILA-Agent 0.1 (démo)', style: mono),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xfff5f7fa),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'En cas d’échecs répétés, contactez votre superviseur.',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: FilledButton(
              onPressed: connect,
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                minimumSize: const Size(0, 49),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Se connecter',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
