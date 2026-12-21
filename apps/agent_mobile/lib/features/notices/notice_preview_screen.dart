// Construire l’aperçu du ticket.
import 'package:flutter/material.dart';
// Conserver la clé de reprise du brouillon.
import 'package:nzila/data/agent_api.dart';
// Additionner les prix exacts.
import 'package:nzila/features/notices/offence.dart';
// Partager la présentation de l’avis.
import 'package:nzila/features/notices/ticket.dart';
// Transmettre le ticket confirmé au service Android.
import 'package:nzila/features/printing/print_result_screen.dart';
// Conserver le thème du terminal.
import 'package:nzila/theme/agent_theme.dart';
// Utiliser la barre et le pied communs.
import 'package:nzila/widgets/agent_widgets.dart';

// E-08 distingue explicitement brouillon et avis enregistré.
class NoticePreviewScreen extends StatefulWidget {
  // Figer le contrôle sélectionné pour cet aperçu.
  const NoticePreviewScreen(
    this.api,
    this.record,
    this.lines,
    this.location, {
    super.key,
  });
  // Session connectée.
  final AgentApi api;
  // Pièces validées.
  final Data record;
  // Toutes les infractions sélectionnées.
  final List<Offence> lines;
  // Lieu à enregistrer.
  final String location;
  // Suivre la confirmation du serveur.
  @override
  // Garder la même référence client pendant les reprises.
  State<NoticePreviewScreen> createState() => _PreviewState();
}

// Attendre la validation avant de proposer une impression.
class _PreviewState extends State<NoticePreviewScreen> {
  // Produire la clé une seule fois pour ce brouillon.
  final key = AgentApi.key();
  // Empêcher les doubles clics.
  bool busy = false;
  // Reprendre la lecture seule si l’émission a déjà réussi.
  String? reference;
  // Présenter les données effectivement enregistrées.
  Data? ticket;
  // Expliquer un refus sans changer de brouillon.
  String? error;

  // Soumettre toutes les lignes en une transaction.
  Future<void> issue() async {
    // Ne jamais soumettre un panier interdit.
    if (busy ||
        widget.lines.isEmpty ||
        widget.lines.any((line) => line.requiresApproval)) {
      return;
    }
    // Bloquer la navigation pendant la confirmation.
    setState(() => busy = true);
    // Conserver le même UUID en cas de perte de réponse.
    try {
      // Reprendre directement la lecture si le serveur a déjà répondu.
      if (reference == null) {
        // Envoyer les codes, jamais un prix calculé côté mobile.
        final result = await widget.api.call(
          'fines',
          key: key,
          body: {
            // Relier le permis à son titulaire.
            'license': widget.record['license'],
            // Vérifier à nouveau la plaque.
            'plate': widget.record['plate'],
            // Enregistrer le lieu tel que relu.
            'location': widget.location,
            // Transmettre toutes les infractions sans doublon.
            'codes': widget.lines.map((line) => line.code).toList(),
          },
        );
        // Seul Laravel attribue la référence définitive.
        reference = result['reference'] as String;
      }
      // Relire les tarifs et l’horodatage réellement enregistrés.
      ticket = await widget.api.call('fines/$reference');
      // Effacer une panne de lecture précédente.
      error = null;
    } on ApiFailure catch (e) {
      // Proposer une reprise sans nouvelle émission.
      error = e.message;
    } finally {
      // Rafraîchir l’aperçu de l’avis.
      if (mounted) setState(() => busy = false);
    }
  }

  // Afficher le reçu sur fond gris comme sur la référence.
  @override
  // Ne présenter un code-barres qu’après attribution du numéro.
  Widget build(BuildContext context) {
    // Utiliser le ticket serveur dès qu’il existe.
    final saved = ticket;
    // Reprendre les lignes figées par PostgreSQL après émission.
    final lines =
        saved == null
            ? widget.lines
            : (saved['items'] as List).cast<Data>().map(Offence.new).toList();
    // Additionner les lignes uniquement pendant la prévisualisation.
    final total =
        saved == null
            ? lines.fold<int>(0, (sum, line) => sum + line.amount)
            : saved['total'] as int;
    // Bloquer la totalité de l’avis si une autorisation manque.
    final blocked = lines.any((line) => line.requiresApproval);
    // Construire le numéro lisible au bas du reçu.
    final number = saved?['ticket_no']?.toString().padLeft(8, '0');
    // Interdire un retour au brouillon déjà validé.
    return PopScope(
      // Garder une issue vers l’accueil pour un avis confirmé.
      canPop: !busy && reference == null,
      // Afficher les commandes en dehors du papier.
      child: Scaffold(
        // Séparer le papier blanc de son support.
        backgroundColor: const Color(0xffdce1e6),
        // Permettre la correction avant soumission.
        appBar: AgentBar(
          'Avis de contravention',
          'E-08',
          showBack: !busy && reference == null,
        ),
        // Conserver toutes les lignes sur un petit écran.
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Limiter la largeur du ticket en mode paysage.
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 410),
                child: ClipPath(
                  // Reproduire la découpe du rouleau.
                  clipper: PaperEdge(),
                  // Réserver un bord autour du contenu.
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 24,
                    ),
                    child: Column(
                      children: [
                        // Marque centrée du ticket.
                        Text(
                          'NZILA',
                          style: heading.copyWith(
                            fontSize: 25,
                            letterSpacing: 4,
                          ),
                        ),
                        // Énoncer le type de document.
                        const Text('AVIS DE CONTRAVENTION', style: heading),
                        // Écarter toute utilisation comme pièce officielle.
                        Text(
                          saved == null
                              ? 'APERÇU • TEST'
                              : 'TEST • SANS VALEUR OFFICIELLE',
                          style: mono.copyWith(fontSize: 11),
                        ),
                        // Séparer les informations de contrôle.
                        const Divider(height: 24),
                        // Afficher uniquement la date réelle d’émission.
                        if (saved != null)
                          TicketLine(
                            'Kinshasa',
                            localDate(saved['created_at'] as String),
                          ),
                        // Lire le matricule de l’agent.
                        TicketLine('Agent', widget.api.agent),
                        // Relier le permis au contrôle.
                        TicketLine(
                          'Permis',
                          widget.record['license'] as String,
                        ),
                        // Afficher la plaque vérifiée.
                        TicketLine('Plaque', widget.record['plate'] as String),
                        // Rappeler le lieu de l’infraction.
                        TicketLine('Lieu', widget.location),
                        // Distinguer le détail tarifaire.
                        const Divider(height: 24),
                        // Présenter le nombre de lignes.
                        TicketLine(
                          'Infractions (${lines.length})',
                          'Montant',
                          bold: true,
                        ),
                        // Garder chaque infraction sur sa propre ligne.
                        for (final line in lines)
                          TicketLine(
                            '${line.code}\n${line.label}',
                            cdf(line.amount),
                          ),
                        // Séparer le total.
                        const Divider(height: 24, thickness: 1.5),
                        // Mettre en évidence le montant exact.
                        TicketLine('TOTAL', cdf(total), bold: true),
                        // Ne jamais représenter un règlement.
                        const Text(
                          'Ce document ne vaut pas reçu de paiement.',
                          textAlign: TextAlign.center,
                        ),
                        // Réserver les références aux avis enregistrés.
                        if (number != null) ...[
                          // Dégager la zone de lecture optique.
                          const SizedBox(height: 18),
                          // Afficher le même motif Code 39 que sur le papier.
                          Row(
                            children: [
                              for (final bit in bars(number).split(''))
                                Expanded(
                                  child: Container(
                                    height: 48,
                                    color:
                                        bit == '1'
                                            ? Colors.black
                                            : Colors.white,
                                  ),
                                ),
                            ],
                          ),
                          // Proposer une lecture manuelle.
                          Text(number, style: mono),
                          // Rendre l’UUID copiable pour l’assistance.
                          SelectableText(
                            reference!,
                            style: mono.copyWith(fontSize: 10),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Signaler la condition qui empêche la validation.
            if (blocked)
              const AgentNote(
                'Émission bloquée • INF-003 nécessite un officier.',
              ),
            // Indiquer la panne sans inventer un succès.
            if (error != null) AgentNote(error!),
            // Revenir à l’accueil sans rouvrir un avis confirmé.
            if (reference != null && !busy)
              TextButton(
                onPressed:
                    () => Navigator.popUntil(
                      context,
                      (r) => r.settings.name == '/agent' || r.isFirst,
                    ),
                child: const Text('Retour à l’accueil'),
              ),
          ],
        ),
        // Séparer émission et impression pour éviter les doublons.
        bottomNavigationBar: AgentFooter(
          // Adapter le libellé à la transaction en cours.
          busy
              ? 'Enregistrement…'
              : saved != null
              ? 'Imprimer le ticket'
              : reference != null
              ? 'Recharger le ticket'
              : 'Confirmer l’émission',
          // Désactiver si le panier ne peut être validé.
          blocked || busy || lines.isEmpty
              ? null
              : saved == null
              ? issue
              :
              // Envoyer le ticket structuré une fois confirmé.
              () => Navigator.pushReplacement(
                context,
                MaterialPageRoute<void>(
                  builder:
                      (_) => PrintResultScreen(
                        reference: reference!,
                        body: printBody(saved),
                        api: widget.api,
                      ),
                ),
              ),
        ),
      ),
    );
  }
}
