import 'dart:async';
import 'package:flutter/material.dart';
import 'package:nzila/features/printing/notice_printer.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/features/control/document_screen.dart';

class PrintResultScreen extends StatefulWidget {
  const PrintResultScreen({
    required this.reference,
    required this.body,
    super.key,
  });
  final String reference, body;
  @override
  State<PrintResultScreen> createState() => _PrintResultState();
}

class _PrintResultState extends State<PrintResultScreen> {
  String state = 'pending';
  bool originalDone = false;
  bool submitting = false;
  String? job;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) send(false);
    });
  }

  Future<void> send(bool copy) async {
    if (submitting) return;
    setState(() {
      submitting = true;
      state = 'pending';
    });
    try {
      final id = await NoticePrinter.submit(
        widget.reference,
        widget.body,
        copy,
      );
      if (!mounted) return;
      job = id;
      await observe();
    } catch (_) {
      if (mounted) setState(() => state = 'failed');
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> observe() async {
    while (mounted && job != null) {
      String value;
      try {
        value = await NoticePrinter.status(job!);
      } catch (_) {
        value = 'unknown';
      }
      if (!mounted) return;
      setState(() {
        state = value;
        if (value == 'completed') originalDone = true;
      });
      if (!['pending', 'blocked'].contains(value)) return;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = switch (state) {
      'completed' =>
        'Travail terminé selon le service Android. Vérifiez la sortie papier.',
      'cancelled' => 'Impression annulée.',
      'failed' =>
        'Impression impossible. Vérifiez le service d’impression du POS.',
      'blocked' => 'Imprimante en attente. Vérifiez le papier et la connexion.',
      'unknown' =>
        'État indisponible. Vérifiez le ticket avant toute autre impression.',
      _ =>
        'Impression en cours. Sélectionnez l’imprimante du POS dans Android.',
    };
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: const AgentBar('Résultat impression', 'E-09'),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Imprimante du terminal', style: heading),
              const SizedBox(height: 8),
              AgentNote('${widget.reference}\n$message'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed:
                        !submitting &&
                                !originalDone &&
                                ['failed', 'cancelled'].contains(state)
                            ? () => send(false)
                            : null,
                    child: const Text('Nouvelle tentative'),
                  ),
                  OutlinedButton(
                    onPressed:
                        !submitting && originalDone && state != 'unknown'
                            ? () => send(true)
                            : null,
                    child: const Text('Duplicata'),
                  ),
                  if (state == 'unknown')
                    TextButton(
                      onPressed:
                          submitting
                              ? null
                              : () async {
                                setState(() => submitting = true);
                                try {
                                  await observe();
                                } finally {
                                  if (mounted) {
                                    setState(() => submitting = false);
                                  }
                                }
                              },
                      child: const Text('Vérifier l’état'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Notifications', style: heading),
                    InfoLine('SMS', Text('Non envoyé')),
                    InfoLine('E-mail', Text('Non envoyé')),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: AgentFooter(
          'Nouvelle verbalisation',
          submitting
              ? null
              : () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute<void>(builder: (_) => const DocumentScreen()),
                (r) => r.settings.name == '/agent' || r.isFirst,
              ),
        ),
      ),
    );
  }
}
