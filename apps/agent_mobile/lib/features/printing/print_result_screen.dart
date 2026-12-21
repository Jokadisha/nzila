import 'dart:async';
import 'package:flutter/material.dart';
import 'package:nzila/features/printing/notice_printer.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/data/agent_api.dart'; // Consigner les résultats de chaque tentative.

class PrintResultScreen extends StatefulWidget {
  const PrintResultScreen({
    required this.reference,
    required this.body,
    // Laisser le canal Android testable sans réseau dans le test de widget.
    this.api,
    // Marquer les réimpressions demandées depuis l’historique.
    this.duplicate = false,
    super.key,
  });
  final String reference, body;
  // Client autorisé à journaliser l’impression.
  final AgentApi? api;
  // Un duplicata conserve la référence originale.
  final bool duplicate;
  @override
  State<PrintResultScreen> createState() => _PrintResultState();
}

class _PrintResultState extends State<PrintResultScreen> {
  String state = 'pending';
  bool originalDone = false;
  bool submitting = false;
  String? job;
  // Ne pas confondre une panne du journal avec une panne de l’imprimante.
  bool logFailed = false;
  // Préserver la clé d’une tentative pendant son suivi.
  String attempt = '';

  // Reporter le statut constaté sans créer un nouvel avis.
  Future<void> report(String value) async {
    // Ne transmettre aucun état transitoire.
    if (widget.api == null) return;
    // Distinguer le succès Android d’une absence de confirmation.
    final result =
        value == 'completed'
            ? 'printed'
            : value == 'unknown'
            ? 'unknown'
            : 'failed';
    // Séparer l’erreur réseau du statut physique.
    try {
      // Conserver la référence de l’avis émis.
      await widget.api!.call(
        'fines/${widget.reference}/prints',
        key: attempt,
        body: {'result': result},
      );
    } on ApiFailure {
      // Informer l’opérateur sans relancer le papier.
      if (mounted) setState(() => logFailed = true);
    }
  }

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
      // Attribuer une clé différente à chaque envoi au service Android.
      attempt = AgentApi.key();
      // Réinitialiser le retour du journal.
      logFailed = false;
      submitting = true;
      state = 'pending';
    });
    try {
      final id = await NoticePrinter.submit(
        widget.reference,
        widget.body,
        copy || widget.duplicate, // Conserver la mention sur chaque reprise.
      );
      if (!mounted) return;
      job = id;
      await observe();
    } catch (_) {
      if (mounted) setState(() => state = 'failed');
      // Journaliser aussi les refus du canal natif.
      await report('failed');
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
      // Ne consigner une issue qu’à la fin de la tentative.
      if (!['pending', 'blocked'].contains(value)) {
        // Reporter le résultat à Laravel.
        await report(value);
        // Une issue inconnue peut être vérifiée à nouveau.
        if (value == 'unknown') attempt = AgentApi.key();
        // Terminer le suivi du travail actuel.
        return;
      }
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
              // Ne présenter aucun statut fictif de SMS ou de courriel.
              if (logFailed)
                const AgentNote(
                  'Résultat non transmis au serveur. Ne réimprimez pas pour cette seule raison.',
                ),
            ],
          ),
        ),
        bottomNavigationBar: AgentFooter(
          // Recharger les avis confirmés à l’accueil.
          'Retour à l’accueil',
          // Conserver le résultat jusqu’à la fin du traitement Android.
          submitting
              ? null
              : () => Navigator.popUntil(
                context,
                (r) => r.settings.name == '/agent' || r.isFirst,
              ),
        ),
      ),
    );
  }
}
