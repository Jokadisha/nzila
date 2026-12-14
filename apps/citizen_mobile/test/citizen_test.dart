import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nzila_citizen/main.dart';

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label).first;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('Historique, détail, paiement simulé et retour au dossier', (
    tester,
  ) async {
    await tester.pumpWidget(const CitizenApp());
    for (final label in [
      'Historique',
      'À payer',
      'Usage du téléphone au volant',
      'Payer 40 000 FC',
      'Carte bancaire',
      'Payer 41 000 FC',
    ]) {
      await tap(tester, label);
    }
    expect(find.text('Paiement confirmé (démo)'), findsOneWidget);
    await tap(tester, 'Retour à l’accueil');
    await tap(tester, 'Usage du téléphone au volant');
    expect(find.text('Voir le reçu'), findsOneWidget);
    expect(find.text('Payer 40 000 FC'), findsNothing);
  });
  testWidgets('Contestation avec explication obligatoire et suivi', (
    tester,
  ) async {
    await tester.pumpWidget(const CitizenApp());
    await tap(tester, 'Contester');
    await tap(tester, 'Déposer la contestation');
    expect(find.text('Décrivez les faits.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Erreur sur la plaque');
    await tap(tester, 'Déposer la contestation');
    expect(find.text('U-05'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Usage du téléphone au volant');
    expect(find.text('Suivre la contestation'), findsOneWidget);
  });
  testWidgets('Signalement de démonstration et confirmation', (tester) async {
    await tester.pumpWidget(const CitizenApp());
    await tap(tester, 'Signaler');
    await tester.scrollUntilVisible(
      find.byType(TextFormField),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextFormField), 'Description fictive');
    await tap(tester, 'Envoyer le signalement');
    expect(find.text('U-09'), findsOneWidget);
    await tap(tester, 'Retour à l’accueil');
    expect(find.text('U-01'), findsOneWidget);
  });
}
