// Construire la page de contrôle.
import 'package:flutter/material.dart';
// Client authentifié du POS.
import 'package:nzila/data/agent_api.dart';
// Afficher l’identité et la recherche.
import 'package:nzila/features/control/control_widgets.dart';
// Passer au véhicule après vérification.
import 'package:nzila/features/control/vehicle_screen.dart';
// Garder la barre de navigation agent.
import 'package:nzila/widgets/agent_widgets.dart';

// E-03 ne divulgue aucune plaque.
class DocumentScreen extends StatelessWidget {
  // Recevoir la session ouverte en E-01.
  const DocumentScreen(this.api, {super.key});
  // Garder le même terminal sur les deux recherches.
  final AgentApi api;
  // Décrire le contrôle du permis.
  @override
  // Demander une confirmation visuelle de l’identité.
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Contrôle du permis', 'E-03', showBack: true),
    body: Lookup(
      label: 'N° de permis',
      hint: 'CD0000000001',
      // Conserver les zéros initiaux du numéro.
      normalize: (v) {
        // Accepter les espaces de lecture.
        final permit = v.toUpperCase().replaceAll(RegExp(r'\s'), '');
        // Limiter les recherches au masque de la recette.
        return RegExp(r'^CD[0-9]{10}$').hasMatch(permit) ? permit : null;
      },
      // Ne pas transmettre les identifiants dans l’URL.
      load: (permit) => api.call('controls/permit', body: {'license': permit}),
      // Afficher l’état civil avant de poursuivre.
      display: (data) => Holder(data['identity'] as Data),
      // Exiger une action de l’agent.
      continueLabel: 'Continuer vers le véhicule',
      // Utiliser le numéro confirmé par le serveur.
      next: (data) => VehicleScreen(api, data['license'] as String),
    ),
  );
}
