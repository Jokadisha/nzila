import 'package:flutter/material.dart';
import '../models/offence.dart';
import '../theme/agent_theme.dart';
import '../widgets/agent_widgets.dart';

class NoticePreviewScreen extends StatefulWidget {
  const NoticePreviewScreen({
    required this.offence,
    required this.location,
    required this.time,
    required this.knownDriver,
    required this.verified,
    super.key,
  });
  final Offence offence;
  final String location;
  final DateTime time;
  final bool knownDriver, verified;
  @override
  State<NoticePreviewScreen> createState() => _NoticePreviewState();
}

class _NoticePreviewState extends State<NoticePreviewScreen> {
  bool requested = false, issued = false;
  void issue() {
    final blocked =
        !widget.knownDriver ||
        !widget.verified ||
        widget.offence.requiresApproval;
    if (!blocked) setState(() => issued = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          blocked
              ? 'Émission bloquée : des contrôles restent à valider.'
              : 'Émission simulée. Aucune impression physique.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final offence = widget.offence;
    return Scaffold(
      appBar: const AgentBar('Prévisualisation avis', 'E-08', showBack: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Panel(
              Column(
                children: [
                  const Text('République démocratique du Congo'),
                  const Text('AVIS DE CONTRAVENTION · NZILA', style: heading),
                  const InfoLine(
                    'Référence',
                    Text('NZ-KIN-2026-000139', style: mono),
                  ),
                  const InfoLine('Plaque', Text('2417 BD 01', style: mono)),
                  InfoLine(
                    'Conducteur',
                    Text(
                      widget.knownDriver
                          ? 'Jean-Claude Mukendi'
                          : 'Non identifié',
                    ),
                  ),
                  InfoLine(
                    'Infraction',
                    Text('${offence.code} ${offence.label}'),
                  ),
                  InfoLine('Montant', Text('${offence.amount} (exemple)')),
                  const InfoLine('Agent', Text('A-0213', style: mono)),
                  Container(
                    width: 104,
                    height: 104,
                    color: const Color(0xff111111),
                  ),
                  const Text('QR de démonstration · non scannable'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Contrôles avant émission', style: heading),
                  InfoLine(
                    'Conducteur identifié',
                    BadgeText(
                      widget.knownDriver ? 'OK' : 'À vérifier',
                      warning: !widget.knownDriver,
                    ),
                  ),
                  for (final label in [
                    'Véhicule identifié',
                    'Infraction du catalogue',
                    'Lieu et heure',
                    'Agent habilité',
                  ])
                    InfoLine(label, const BadgeText('OK')),
                  Text(
                    '${widget.location} · ${TimeOfDay.fromDateTime(widget.time).format(context)}',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                  InfoLine(
                    'Vérification du permis tracée',
                    BadgeText(
                      widget.verified ? 'OK' : 'À vérifier',
                      warning: !widget.verified,
                    ),
                  ),
                  InfoLine(
                    'Validation d’un officier',
                    BadgeText(
                      offence.requiresApproval
                          ? (requested ? 'En attente' : 'Requise')
                          : 'Non requise',
                      warning: offence.requiresApproval,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Destinataires des notifications', style: heading),
                  if (widget.knownDriver) const Text('• Conducteur'),
                  const Text('• Propriétaire (Éliane Tshimanga)'),
                ],
              ),
            ),
            if (offence.requiresApproval)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xfff2b705),
                    foregroundColor: ink,
                  ),
                  onPressed:
                      requested ? null : () => setState(() => requested = true),
                  child: Text(
                    requested
                        ? 'Validation demandée (simulation)'
                        : 'Demander la validation de l’officier V-004',
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: AgentFooter(
        issued ? 'Avis émis (simulation)' : 'Émettre et imprimer',
        issued ? null : issue,
      ),
    );
  }
}
