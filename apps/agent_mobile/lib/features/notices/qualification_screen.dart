import 'package:flutter/material.dart';
import 'package:nzila/features/notices/offence.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/widgets/agent_widgets.dart';
import 'package:nzila/features/notices/notice_preview_screen.dart';

class QualificationScreen extends StatefulWidget {
  const QualificationScreen({
    required this.knownDriver,
    required this.verified,
    super.key,
  });
  final bool knownDriver, verified;
  @override
  State<QualificationScreen> createState() => _QualificationState();
}

class _QualificationState extends State<QualificationScreen> {
  String place = 'Gombe',
      detail = 'Avenue de la Libération, carrefour Intendance';
  Offence selected = catalogue[2];
  void preview() {
    if (place.trim().isEmpty || detail.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Renseignez le lieu et sa précision.')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder:
            (_) => NoticePreviewScreen(
              offence: selected,
              location: '${place.trim()} · ${detail.trim()}',
              knownDriver: widget.knownDriver,
              verified: widget.verified,
              time: DateTime.now(),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Qualification', 'E-07', showBack: true),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AgentInput('Lieu', place, (v) => place = v),
          const SizedBox(height: 12),
          AgentInput('Précision du lieu', detail, (v) => detail = v),
          const SizedBox(height: 12),
          const Text(
            'Infraction (barème fictif)',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          for (final item in catalogue)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color:
                    item == selected ? const Color(0xffe7eff8) : Colors.white,
                border: Border.all(
                  color: item == selected ? navy : edge,
                  width: item == selected ? 2 : 1,
                ),
              ),
              child: RadioListTile<Offence>(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                value: item,
                groupValue: selected,
                onChanged: (v) => setState(() => selected = item),
                title: Text(item.code, style: mono.copyWith(fontSize: 12)),
                subtitle: Text(item.label),
                secondary: Text(
                  item.amount,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          if (selected.requiresApproval)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: AgentNote(
                'Validation supplémentaire exigée pour certaines infractions (ici INF-003).',
              ),
            ),
        ],
      ),
    ),
    bottomNavigationBar: AgentFooter('Aperçu de l’avis', preview),
  );
}
