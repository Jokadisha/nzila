// Contrôler le véhicule présenté.
import 'package:flutter/material.dart';
// Conserver les appels authentifiés.
import 'package:nzila/data/agent_api.dart';
// Mutualiser les résultats du registre.
import 'package:nzila/features/control/control_widgets.dart';
// Consulter le conducteur après lecture des pièces.
import 'package:nzila/features/control/driver_screen.dart';
// Utiliser l’en-tête agent.
import 'package:nzila/widgets/agent_widgets.dart';

// E-04 vérifie la plaque dans le contexte du permis.
class VehicleScreen extends StatelessWidget {
  // Interdire tout rapprochement sur plaque seule.
  const VehicleScreen(this.api, this.permit, {super.key});
  // Client de l’agent.
  final AgentApi api;
  // Permis contrôlé en E-03.
  final String permit;
  // Réunir les attributs et pièces de la fiche.
  Widget vehicle(Data record) {
    // Lire la fiche associée à la paire.
    final car = record['profile']['vehicle'] as Data;
    // Présenter d’abord les éléments permettant la comparaison physique.
    return Column(
      children: [
        Section('Véhicule · Test', {
          'Plaque': record['plate'],
          'Marque': car['brand'],
          'Modèle': car['model'],
          'Année': car['year'],
          'Couleur': car['color'],
          'Châssis': car['chassis'],
          'Carburant': car['fuel'],
          'Usage': car['usage'],
        }),
        // Le propriétaire peut être différent du conducteur.
        Section('Propriété', {
          'Propriétaire': car['owner'],
          'Qualité du conducteur': car['relationship'],
        }),
        // Ne pas assimiler une date de fin à une validation officielle.
        for (final doc in (car['documents'] as List).cast<Data>())
          Section(value(doc['type']), {
            'Référence': doc['number'],
            'Émetteur': doc['issuer'],
            'Délivrance': date(doc['issued']),
            'Échéance': date(doc['expires']),
          }),
        // Signaler les pièces manquantes.
        if ((car['documents'] as List).isEmpty)
          const AgentNote('Aucune pièce enregistrée.'),
      ],
    );
  }

  // Laisser l’agent examiner les pièces avant de poursuivre.
  @override
  // Construire la recherche de plaque.
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Véhicule', 'E-04', showBack: true),
    body: Lookup(
      label: 'Plaque d’immatriculation',
      hint: '0001 ZZ 01',
      contextLabel: 'Permis • $permit',
      // Accepter la saisie avec ou sans séparateurs.
      normalize: (v) {
        // Uniformiser les caractères du registre.
        final raw = v.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
        // Ne rechercher que les références complètes.
        if (!RegExp(r'^[0-9]{4}[A-Z]{2}[0-9]{2}$').hasMatch(raw)) {
          return null;
        }
        // Conserver la plaque en texte.
        return '${raw.substring(0, 4)} ${raw.substring(4, 6)} ${raw.substring(6)}';
      },
      // Demander le véhicule uniquement pour le permis affiché.
      load: (plate) async {
        // Contrôler la paire en base.
        final record = await api.call(
          'controls',
          body: {'license': permit, 'plate': plate},
        );
        // Rendre explicite la nécessité de migrer le serveur.
        if (record['profile'] == null) {
          throw const ApiFailure(
            'Fiche absente. Vérifiez la migration du registre.',
          );
        }
        // Transporter le dossier complet vers E-05.
        return record;
      },
      // Afficher la fiche avant toute navigation.
      display: vehicle,
      continueLabel: 'Voir la fiche conducteur',
      next: (record) => DriverScreen(api, record),
    ),
  );
}
