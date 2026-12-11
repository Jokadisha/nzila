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
}
