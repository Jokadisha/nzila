// Présenter la fiche vérifiée du conducteur.
import 'package:flutter/material.dart';
// Maintenir la session du terminal.
import 'package:nzila/data/agent_api.dart';
// Réutiliser le portrait et les rubriques.
import 'package:nzila/features/control/control_widgets.dart';
// Consulter toutes les pages du registre.
import 'package:nzila/features/history/history_screen.dart';
// Formater les francs sans arrondi.
import 'package:nzila/features/notices/offence.dart';
// Convertir les dates UTC en heure de Kinshasa.
import 'package:nzila/features/notices/ticket.dart';
// Conserver la navigation de terrain.
import 'package:nzila/widgets/agent_widgets.dart';

// E-05 distingue les documents des mesures administratives.
class DriverScreen extends StatelessWidget {
  // Conserver le dossier contrôlé en E-04.
  const DriverScreen(this.api, this.record, {super.key});
  // Client authentifié.
  final AgentApi api;
  // Fiche de l’unité.
  final Data record;
  // Présenter les informations sans décision automatisée.
  @override
  // Regrouper les champs en sections courtes.
  Widget build(BuildContext context) {
    // Obtenir les documents de test.
    final profile = record['profile'] as Data;
    // Détails du permis.
    final permit = profile['permit'] as Data;
    // Relation entre le conducteur et le véhicule.
    final car = profile['vehicle'] as Data;
    // Mesures déclarées par le registre.
    final measures = (profile['measures'] as List).cast<Data>();
    // Ne pas déduire une authentification de la seule existence en base.
    final check = profile['verification'] as Data;
    // Distinguer une absence de données d’un résultat officiel.
    final anomalies = (check['anomalies'] as List).join(' • ');
    // Construire l’historique synthétique.
    final history = (record['history'] as List).cast<Data>();
    // Laisser l’écran défiler même sur un petit POS.
    return Scaffold(
      appBar: const AgentBar('Fiche conducteur', 'E-05', showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Identifier le titulaire sans substituer le propriétaire.
          Holder(profile['identity'] as Data),
          // Présenter les champs du document.
          Section('Permis de conduire', {
            'Numéro': record['license'],
            'Catégories': (permit['categories'] as List).join(', '),
            'Délivrance': date(permit['issued']),
            'Expiration': date(permit['expires']),
            'Autorité': permit['authority'],
            'Lieu de délivrance': permit['place'],
            'Restrictions': permit['restrictions'] ?? 'Aucune enregistrée',
            'Renouvellement': date(permit['renewed']),
          }),
          // Rappeler la source temporelle des calculs.
          Section('Antécédents · unité de test', {
            'Contraventions': record['previous'],
            'Infractions sur 12 mois': record['offenses_year'],
            'Avis impayés': record['unpaid'],
            'Reste dû': cdf(record['due'] as int),
            'Dernière infraction (émission)':
                record['last_fine'] == null
                    ? 'Aucune enregistrée'
                    : localDate(record['last_fine'] as String),
            'Récidive': 'Non évaluée · critères à valider',
          }),
          // Donner accès aux lignes des derniers avis avant E-06.
          if (history.isNotEmpty)
            ExpansionTile(
              title: const Text('Historique des infractions'),
              children: [
                // Afficher les dates et libellés historiques.
                for (final row in history)
                  ListTile(
                    title: Text(localDate(row['created_at'] as String)),
                    subtitle: Text(
                      (row['items'] as List)
                          .map((item) => item['label'])
                          .join('\n'),
                    ),
                  ),
              ],
            ),
          // Limiter la conclusion aux seules données disponibles.
          Section('Situation administrative', {
            'Contestations ouvertes': record['appeals'],
            // Rendre explicites les trois types de mesures possibles.
            for (final type in [
              'Suspension',
              'Interdiction de conduire',
              'Retrait du permis',
            ])
              type:
                  measures.any((m) => m['type'] == type)
                      ? 'Voir la mesure'
                      : 'Aucune enregistrée',
          }),
          // Ne pas inventer de date ou d’autorité.
          for (final m in measures)
            Section(value(m['type']), {
              'Début': date(m['start']),
              'Fin': date(m['end']),
              'Autorité': m['authority'],
            }),
          // Ne présenter que les véhicules effectivement rattachés.
          Section('Véhicule associé', {
            'Plaque': record['plate'],
            'Marque': car['brand'],
            'Modèle': car['model'],
            'Qualité': car['relationship'],
          }),
          // Ne revendiquer aucune consultation de la CONADEP.
          Section('Authentification du document', {
            'CONADEP': 'Non vérifié · service non connecté',
            'Dernière vérification':
                check['checked_at'] == null
                    ? 'Jamais'
                    : localDate(check['checked_at'] as String),
            'Source': check['source'],
            'Anomalies documentaires':
                anomalies.isEmpty ? 'Aucune signalée localement' : anomalies,
          }),
        ],
      ),
      // Continuer sans perdre le contrôle initial.
      bottomNavigationBar: AgentFooter(
        'Voir les antécédents',
        () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => HistoryScreen(api, record)),
        ),
      ),
    );
  }
}
