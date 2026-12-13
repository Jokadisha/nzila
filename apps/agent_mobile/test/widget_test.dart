import 'package:nzila/features/notices/qualification_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nzila/main.dart';

void main() {
  testWidgets(
    'La connexion de démonstration valide le code avant d’ouvrir l’accueil',
    (tester) async {
      await tester.pumpWidget(const NzilaApp());
      final code = find.byType(TextFormField).last;
      await tester.enterText(code, '111111');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
      expect(find.text('Code de démonstration incorrect.'), findsOneWidget);
      await tester.enterText(code, '482913');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();
      expect(find.text('Bonjour Rachel'), findsOneWidget);
      await tester.tap(find.text('Synchronisation'));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );
  testWidgets('Contrôle puis recherche dans le registre simulé', (
    tester,
  ) async {
    await tester.pumpWidget(const NzilaApp());
    for (final label in [
      'Se connecter',
      'Nouvelle verbalisation',
      'Vérifier le permis',
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Résultat simulé pour'), findsOneWidget);
    await tester.tap(find.text('Continuer : véhicule'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'INCONNUE');
    await tester.tap(find.text('Rechercher le véhicule'));
    await tester.pump();
    expect(find.textContaining('Aucun véhicule trouvé'), findsOneWidget);
    expect(find.text('Éliane Tshimanga'), findsNothing);
  });
  testWidgets(
    'La fiche conducteur ouvre les historiques du conducteur et du véhicule',
    (tester) async {
      await tester.pumpWidget(const NzilaApp());
      for (final label in [
        'Se connecter',
        'Rechercher un véhicule',
        'Voir la fiche conducteur',
        'Voir les antécédents',
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(find.text('E-06'), findsOneWidget);
      expect(find.text('NZ-KIN-2026-000087'), findsNWidgets(2));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Jean-Claude Mukendi'), findsOneWidget);
    },
  );
  testWidgets('Une demande de validation ne permet pas l’émission', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: QualificationScreen(knownDriver: true, verified: true),
      ),
    );
    await tester.tap(find.text('Aperçu de l’avis'));
    await tester.pumpAndSettle();
    expect(find.text('80 000 FC (exemple)'), findsOneWidget);
    final request = find.text('Demander la validation de l’officier V-004');
    await tester.scrollUntilVisible(request, 300);
    await tester.tap(request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Émettre et imprimer'));
    await tester.pump();
    expect(find.textContaining('Émission bloquée'), findsOneWidget);
  });
}
