// Afficher le champ plaque.
import 'package:flutter/material.dart';
// Rechercher le couple de documents.
import 'package:nzila/data/agent_api.dart';
// Ouvrir la fiche uniquement après réponse.
import 'package:nzila/features/control/driver_screen.dart';
// Conserver la présentation des étapes.
import 'package:nzila/widgets/agent_widgets.dart';

// E-04 attend les deux documents.
class VehicleScreen extends StatefulWidget {
  // Utiliser la référence issue de E-03.
  const VehicleScreen(this.api, this.permit, {super.key});
  // Client authentifié.
  final AgentApi api;
  // Permis normalisé.
  final String permit;
  // Conserver localement la saisie.
  @override
  // Séparer les états de recherche.
  State<VehicleScreen> createState() => _VehicleState();
}

// Ne pas réutiliser les résultats d’une recherche antérieure.
class _VehicleState extends State<VehicleScreen> {
  // Plaque et erreur de la dernière recherche.
  String plate = '', error = '';
  // Empêcher une seconde recherche simultanée.
  bool busy = false;

  // Comparer la plaque et le permis aux valeurs enregistrées.
  Future<void> search() async {
    // Accepter une saisie compacte ou espacée.
    final raw = plate.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    // Vérifier le format avant d’appeler Laravel.
    if (!RegExp(r'^[0-9]{4}[A-Z]{2}[0-9]{2}$').hasMatch(raw)) {
      // Ne jamais inventer une correspondance.
      setState(() => error = 'Format attendu • 0000 AA 01');
      // Laisser le champ modifiable.
      return;
    }
    // Capturer le couple exact au départ de la recherche.
    final pair = {
      'license': widget.permit,
      'plate':
          '${raw.substring(0, 4)} ${raw.substring(4, 6)} ${raw.substring(6)}',
    };
    // Bloquer le bouton.
    setState(() => busy = true);
    // Attendre la confirmation du registre.
    try {
      // Effectuer la recherche réelle.
      final result = await widget.api.call('controls', body: pair);
      // Ne pas changer de route après fermeture de l’écran.
      if (!mounted) return;
      // Effacer une éventuelle erreur précédente.
      error = '';
      // Ouvrir la fiche du couple retourné.
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => DriverScreen(widget.api, result),
        ),
      );
    } on ApiFailure catch (e) {
      // Montrer le refus ou la panne réseau.
      if (mounted) setState(() => error = e.message);
    } finally {
      // Réactiver la saisie.
      if (mounted) setState(() => busy = false);
    }
  }

  // Construire la recherche.
  @override
  // Rappeler le permis pour réduire les erreurs de saisie.
  Widget build(BuildContext context) => Scaffold(
    // Identifier le véhicule.
    appBar: const AgentBar('Véhicule', 'E-04', showBack: true),
    // Empiler les champs.
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Afficher le numéro du contrôle actif.
        AgentNote('Permis • ${widget.permit}'),
        // Interdire les changements pendant la requête.
        TextField(
          enabled: !busy,
          onChanged: (v) => plate = v,
          decoration: const InputDecoration(
            labelText: 'Plaque d’immatriculation',
          ),
        ),
        // Montrer uniquement une erreur constatée.
        if (error.isNotEmpty) AgentNote(error),
      ],
    ),
    // Envoyer le contrôle au serveur.
    bottomNavigationBar: AgentFooter(
      busy ? 'Vérification…' : 'Rechercher le véhicule',
      busy ? null : search,
    ),
  );
}
