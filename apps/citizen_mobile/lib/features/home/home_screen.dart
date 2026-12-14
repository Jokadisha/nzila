import 'package:flutter/material.dart';
import '../../demo.dart';
import '../../ui.dart';
import '../../theme.dart';
import '../fines/history_screen.dart';
import '../payments/payment_screen.dart';
import '../appeals/appeal_screen.dart';
import '../reports/report_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  final fines = demoFines();
  @override
  void dispose() {
    for (final f in fines) {
      f.dispose();
    }
    super.dispose();
  }

  void start(bool payment) {
    final due = fines.where((f) => f.status == Status.due);
    if (due.length != 1) {
      open(context, HistoryScreen(fines, initial: 1));
      return;
    }
    open(context, payment ? PaymentScreen(due.first) : AppealScreen(due.first));
  }

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('₣', 'Payer', 'Régler une contravention', () => start(true)),
      ('✎', 'Contester', 'Demander un réexamen', () => start(false)),
      (
        '⚑',
        'Signaler',
        'Un comportement d’agent',
        () => open(context, const ReportScreen()),
      ),
      (
        '☰',
        'Historique',
        'Toutes mes contraventions',
        () => open(context, HistoryScreen(fines)),
      ),
    ];
    return PageFrame(1, 'Mes contraventions', [
      Container(
        height: 140,
        decoration: BoxDecoration(
          color: navy,
          borderRadius: BorderRadius.circular(16),
        ),
        child: PageView(
          children: [
            for (final (i, item)
                in const [
                  (
                    'Vignette',
                    'À renouveler le 31 déc. 2026',
                    'Date d’exemple',
                  ),
                  (
                    'Contraventions',
                    'Consultez vos avis',
                    'Données de démonstration',
                  ),
                  (
                    'Contestations',
                    'Suivez votre dossier',
                    'Parcours de démonstration',
                  ),
                ].indexed)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: DefaultTextStyle(
                  style: const TextStyle(
                    fontFamily: 'PlexSans',
                    color: Colors.white,
                    fontSize: 12,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Informations utiles'),
                          Text('${i + 1} / 3'),
                        ],
                      ),
                      Text(item.$1, style: heading.copyWith(fontSize: 21)),
                      Text(item.$2, style: const TextStyle(fontSize: 15)),
                      Text(item.$3),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      const Text('Actions rapides', style: small),
      for (final offset in [0, 2])
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in tiles.skip(offset).take(2)) ...[
                if (item != tiles[offset]) const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: item.$4,
                    child: card([
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xfff2b705),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(item.$1, style: heading),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        item.$2,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(item.$3, style: small),
                    ]),
                  ),
                ),
              ],
            ],
          ),
        ),
      const Text('Dernières contraventions', style: small),
      for (final f in fines.take(2)) FineTile(f),
    ]);
  }
}
