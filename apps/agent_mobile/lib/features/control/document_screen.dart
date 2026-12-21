// Contrôler le format avant la recherche sur le serveur.
import 'package:flutter/material.dart';
// Conserver la session du POS.
import 'package:nzila/data/agent_api.dart';
// Associer le véhicule avant de révéler le dossier.
import 'package:nzila/features/control/vehicle_screen.dart';
// Réutiliser la charte commune.
import 'package:nzila/widgets/agent_widgets.dart';

// E-03 collecte le numéro sans prétendre vérifier un registre national.
class DocumentScreen extends StatefulWidget {
  // Recevoir la session ouverte.
  const DocumentScreen(this.api, {super.key});
  // Communiquer avec l’unité authentifiée.
  final AgentApi api;
  // Isoler la saisie de chaque contrôle.
  @override
  // Repartir d’un permis vide.
  State<DocumentScreen> createState() => _DocumentState();
}

// Éviter tout numéro par défaut.
class _DocumentState extends State<DocumentScreen> {
  // Numéro conservé comme chaîne pour les zéros initiaux.
  String permit = '';
  // Construire la première étape documentaire.
  @override
  // Reporter la validation du couple à E-04.
  Widget build(BuildContext context) => Scaffold(
    // Identifier le parcours.
    appBar: const AgentBar('Contrôle documentaire', 'E-03', showBack: true),
    // Garder le formulaire accessible avec le clavier.
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Uniformiser les espaces et les minuscules.
        AgentInput(
          'N° de permis',
          '',
          (v) => setState(() => permit = v.toUpperCase().replaceAll(' ', '')),
        ),
        // Expliquer le format du registre local.
        const AgentNote(
          'CD suivi de 10 chiffres. La vérification se fait avec la plaque à l’étape suivante.',
        ),
      ],
    ),
    // Ne transmettre que les permis du jeu local.
    bottomNavigationBar: AgentFooter(
      'Continuer vers le véhicule',
      // Désactiver la suite pour les numéros incomplets.
      RegExp(r'^CD[0-9]{10}$').hasMatch(permit)
          // Transmettre le permis saisi à l’écran véhicule.
          ? () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => VehicleScreen(widget.api, permit),
            ),
          )
          // Maintenir le bouton inactif.
          : null,
    ),
  );
}
