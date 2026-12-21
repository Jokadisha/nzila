// Utiliser les composants Material des écrans terrain.
import 'package:flutter/material.dart';
// Piloter les interactions sans téléphone.
import 'package:flutter_test/flutter_test.dart';
// Reproduire uniquement le transport dans ces tests de widgets.
import 'package:nzila/data/agent_api.dart';
// Vérifier la connexion obligatoire.
import 'package:nzila/features/auth/login_screen.dart';
// Tester les deux validations documentaires.
import 'package:nzila/features/control/document_screen.dart';
// Entrer dans la sélection multiple.
import 'package:nzila/features/notices/qualification_screen.dart';
// Lire l’état du bouton de confirmation.
import 'package:nzila/widgets/agent_widgets.dart';

// Contrat local pour les seuls tests graphiques.
class TestApi extends AgentApi {
  // Ne jamais appeler le réseau.
  TestApi() : super('Agent', '');
  // Décrire le dossier contrôlé.
  static const record = {
    'license': 'CD0000000001',
    'plate': '0001 ZZ 01',
    'assignment': {'place': 'Gombe', 'detail': 'Centre'},
  };
  // Définir les choix de la recette.
  final items = [
    // Première ligne autorisée.
    {'code': 'INF-001', 'amount': 30000, 'label': 'Vitesse'},
    // Deuxième ligne autorisée.
    {'code': 'INF-002', 'amount': 60000, 'label': 'Feu'},
    // Ligne nécessitant un officier.
    {'code': 'INF-003', 'amount': 80000, 'label': 'Assurance'},
  ];
  // Intercepter les requêtes de l’écran.
  @override
  // Retourner une réponse déterministe.
  Future<Data> call(
    String path, {
    Data? body,
    String? key,
    bool logout = false,
  }) async {
    // Émuler uniquement les routes sollicitées.
    switch (path) {
      // Retourner le titulaire sans plaque.
      case 'controls/permit':
        // Écarter le permis absent du registre de test.
        if (body!['license'] != record['license']) {
          throw const ApiFailure('Permis absent');
        }
        // Injecter uniquement une identité de test.
        return {
          'license': body['license'],
          'identity': {
            'firstname': 'Ana',
            'surname': 'Mbuyi',
            'postname': 'Kalala',
          },
        };
      // Vérifier le second document sur le même dossier.
      case 'controls':
        // Contrôler le format transmis par le terminal.
        expect(body!['plate'], record['plate']);
        // Conserver le document validé à la première étape.
        expect(body['license'], record['license']);
        // Simuler uniquement la projection du test graphique.
        return {
          ...record,
          'previous': 0,
          'history': [],
          'due': 0,
          'profile': {
            'vehicle': {
              'brand': 'Toyota',
              'owner': 'Parc de test',
              'documents': [
                {'type': 'Carte rose'},
              ],
            },
            'permit': {
              'categories': ['B'],
            },
            'identity': {'firstname': 'Ana'},
            'measures': [],
            'verification': {'anomalies': []},
          },
        };
      // Servir le catalogue.
      case 'offenses':
        return {'items': items};
      // Vérifier la demande sans montant client.
      case 'fines':
        // Confirmer la sélection.
        expect(body!['codes'], ['INF-001', 'INF-002']);
        // Interdire la fixation du total local.
        expect(body.containsKey('total'), isFalse);
        // Contrôler la présence de la clé.
        expect(key, isNotEmpty);
        // Répondre par la référence du serveur.
        return {'reference': 'abc'};
      // Charger le ticket après confirmation.
      case 'fines/abc':
        // Fournir les lignes figées.
        return {
          ...record,
          'ticket_no': 42,
          'total': 90000,
          'items': items.take(2).toList(),
          'created_at': '2026-12-21T10:00:00Z',
        };
      // Signaler toute requête inattendue.
      default:
        throw StateError(path);
    }
  }
}

// Grouper les interactions communes.
Future<void> select(WidgetTester tester, int index) async {
  // Retrouver le choix par sa position.
  final finder = find.byType(CheckboxListTile).at(index);
  // Faire défiler la liste.
  await tester.ensureVisible(finder);
  // Basculer la case.
  await tester.tap(finder);
  // Terminer l’animation.
  await tester.pumpAndSettle();
}

// Vérifier le parcours d’émission.
void main() {
  // Distinguer la saisie, le résultat et le passage à l’écran suivant.
  testWidgets('E-03 à E-05 : relire chaque fiche avant de continuer', (
    tester,
  ) async {
    // Démarrer au contrôle du permis.
    await tester.pumpWidget(MaterialApp(home: DocumentScreen(TestApi())));
    // Rechercher un document inconnu.
    await tester.enterText(find.byType(TextField), 'CD9999999999');
    // Attendre le refus.
    await tester.pumpAndSettle();
    // Ne pas permettre de poursuivre.
    expect(find.text('Permis absent'), findsOneWidget);
    // Présenter le bon document.
    await tester.enterText(find.byType(TextField), 'cd0000000001');
    // Attendre le titulaire.
    await tester.pumpAndSettle();
    // Rester sur la première page.
    expect(find.text('Ana'), findsOneWidget);
    // Modifier le permis doit invalider la fiche.
    await tester.enterText(find.byType(TextField), 'CD');
    // Redessiner le formulaire.
    await tester.pumpAndSettle();
    // Supprimer les données personnelles périmées.
    expect(find.text('Ana'), findsNothing);
    // Valider de nouveau le permis.
    await tester.enterText(find.byType(TextField), 'CD0000000001');
    // Attendre le résultat.
    await tester.pumpAndSettle();
    // Confirmer le premier document.
    await tester.tap(find.text('Continuer vers le véhicule'));
    // Ouvrir la recherche de plaque.
    await tester.pumpAndSettle();
    // Accepter une plaque compacte.
    await tester.enterText(find.byType(TextField), '0001zz01');
    // Afficher la fiche du véhicule.
    await tester.pumpAndSettle();
    // Vérifier la marque avant de continuer.
    expect(find.text('Toyota'), findsOneWidget);
    // Passer à la fiche complète uniquement sur demande.
    await tester.tap(find.text('Voir la fiche conducteur'));
    // Attendre la navigation.
    await tester.pumpAndSettle();
    // Vérifier l’accès aux antécédents.
    expect(find.text('Voir les antécédents'), findsOneWidget);
  });

  // Refuser les identifiants absents.
  testWidgets('E-01 exige les trois preuves', (tester) async {
    // Ouvrir le formulaire vide.
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    // Tenter la connexion.
    await tester.tap(find.text('Se connecter'));
    // Afficher le message.
    await tester.pump();
    // Garder le formulaire ouvert.
    expect(find.text('Complétez les trois champs.'), findsOneWidget);
  });
  // Vérifier les deux branches métier.
  for (final blocked in [false, true]) {
    // Séparer le scénario officier et le scénario autorisé.
    testWidgets('E-07 et E-08, blocage officier = $blocked', (tester) async {
      // Charger le catalogue distant.
      await tester.pumpWidget(
        MaterialApp(home: QualificationScreen(TestApi(), TestApi.record)),
      );
      // Attendre les trois choix.
      await tester.pumpAndSettle();
      // Renseigner la commune.
      expect(find.text('Gombe'), findsOneWidget);
      // Le serveur fournit également la précision.
      expect(find.text('Centre'), findsOneWidget);
      // Ne jamais saisir le lieu à la main.
      expect(find.byType(TextFormField), findsNothing);
      // Cocher une première ligne.
      await select(tester, 0);
      // Tester le retrait de ligne.
      await select(tester, 0);
      // Vérifier le retour à zéro.
      expect(find.textContaining('0 sélection'), findsOneWidget);
      // Rétablir le premier choix.
      await select(tester, 0);
      // Ajouter la seconde infraction.
      await select(tester, blocked ? 2 : 1);
      // Entrer dans l’aperçu.
      await tester.tap(find.text('Aperçu de l’avis'));
      // Finir la navigation.
      await tester.pumpAndSettle();
      // Séparer les refus du cas nominal.
      if (blocked) {
        // L’agent ne peut émettre cet avis.
        expect(
          tester.widget<AgentFooter>(find.byType(AgentFooter)).onPressed,
          isNull,
        );
        // Arrêter avant envoi.
        return;
      }
      // Contrôler le cumul.
      expect(find.text('90 000 CDF'), findsOneWidget);
      // Confirmer explicitement.
      await tester.tap(find.text('Confirmer l’émission'));
      // Attendre le retour de lecture.
      await tester.pumpAndSettle();
      // Vérifier la numérotation serveur.
      expect(find.textContaining('00000042'), findsWidgets);
      // Autoriser enfin l’impression.
      expect(find.text('Imprimer le ticket'), findsOneWidget);
    });
  }
}
