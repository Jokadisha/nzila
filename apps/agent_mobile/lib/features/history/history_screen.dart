import 'package:nzila/features/notices/qualification_screen.dart';
import 'package:flutter/material.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/theme/agent_theme.dart';

typedef _Notice = ({String id, String detail, String amount, String status});
const _phone = (
  id: '000087',
  detail: '03/09/2026 · INF-005 Téléphone au volant',
  amount: '40 000 FC',
  status: 'Impayée',
);
const _driver = [
  _phone,
  (
    id: '000052',
    detail: '14/06/2026 · INF-006 Ceinture',
    amount: '20 000 FC',
    status: 'Payée',
  ),
  (
    id: '000031',
    detail: '02/04/2026 · INF-004 Stationnement interdit',
    amount: '25 000 FC',
    status: 'Annulée',
  ),
];
const _vehicle = [
  (
    id: '000109',
    detail: '12/10/2026 · INF-001 Excès de vitesse',
    amount: '30 000 FC',
    status: 'Contestée',
  ),
  _phone,
  (
    id: '000012',
    detail: '21/01/2026 · INF-007 Contrôle technique',
    amount: '50 000 FC',
    status: 'Payée',
  ),
];

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    this.knownDriver = true,
    this.verified = false,
    super.key,
  });
  final bool knownDriver, verified;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Antécédents', 'E-06', showBack: true),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HistoryPanel('Conducteur', knownDriver ? _driver : const []),
          const SizedBox(height: 12),
          const _HistoryPanel('Véhicule 2417 BD 01', _vehicle),
          const SizedBox(height: 12),
          const AgentNote(
            'Un dossier peut être lié aux deux historiques sans être additionné deux fois dans une même synthèse.',
          ),
        ],
      ),
    ),
    bottomNavigationBar: AgentFooter(
      'Qualifier l’infraction',
      () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder:
              (_) => QualificationScreen(
                knownDriver: knownDriver,
                verified: verified,
              ),
        ),
      ),
    ),
  );
}

class _HistoryPanel extends StatelessWidget {
  const _HistoryPanel(this.title, this.notices);
  final String title;
  final List<_Notice> notices;
  @override
  Widget build(BuildContext context) => Panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: heading),
        if (notices.isEmpty)
          const Text('Aucun historique conducteur disponible.'),
        for (final n in notices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NZ-KIN-2026-${n.id}',
                        style: mono.copyWith(fontSize: 13),
                      ),
                      Text(
                        n.detail,
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                      Text(
                        n.amount,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                BadgeText(
                  n.status,
                  warning: n.status != 'Payée',
                  neutral: n.status == 'Annulée',
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
