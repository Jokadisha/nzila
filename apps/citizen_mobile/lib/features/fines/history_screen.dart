import 'package:flutter/material.dart';
import '../../demo.dart';
import '../../theme.dart';
import '../../ui.dart';
import 'detail_screen.dart';

class FineTile extends StatelessWidget {
  const FineTile(this.fine, {super.key});
  final Fine fine;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: fine,
    builder:
        (_, child) => InkWell(
          onTap: () => open(context, DetailScreen(fine)),
          child: Panel(
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fine.reference,
                        style: mono.copyWith(fontSize: 12, color: muted),
                      ),
                      Text(
                        fine.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      fc(fine.amount),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    tag(fine.status.label),
                  ],
                ),
              ],
            ),
          ),
        ),
  );
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen(this.fines, {this.initial = 0, super.key});
  final List<Fine> fines;
  final int initial;
  @override
  State<HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends State<HistoryScreen> {
  late int selected = widget.initial;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(widget.fines),
    builder: (_, child) {
      final results = widget.fines.where(
        (f) => selected == 0 || f.status.index == selected - 1,
      );
      return PageFrame(2, 'Mes contraventions', [
        Row(
          children: [
            for (final (i, label)
                in const ['Toutes', 'À payer', 'Contestées', 'Payées'].indexed)
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: i == selected ? navy : Colors.white,
                    foregroundColor: i == selected ? Colors.white : ink,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  onPressed: () => setState(() => selected = i),
                  child: Text(label, style: const TextStyle(fontSize: 12)),
                ),
              ),
          ],
        ),
        if (results.isEmpty) note('Aucune contravention dans cette catégorie.'),
        for (final f in results) FineTile(f),
      ]);
    },
  );
}
