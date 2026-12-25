// Construire le formulaire de connexion.
import 'package:flutter/material.dart';
// Accéder au compte enregistré sur le serveur.
import 'package:nzila/data/agent_api.dart';
// Ouvrir l’accueil après authentification.
import 'package:nzila/features/home/home_screen.dart';
// Préserver la palette NZILA.
import 'package:nzila/theme/agent_theme.dart';
// Réutiliser les composants du terminal.
import 'package:nzila/widgets/agent_widgets.dart';

// E-01 ne fournit aucune identité par défaut.
class LoginScreen extends StatefulWidget {
  // Conserver le point d’entrée existant.
  const LoginScreen({super.key});
  // Créer le formulaire de session.
  @override
  // Isoler les saisies de ce terminal.
  State<LoginScreen> createState() => _LoginState();
}

// Effacer les secrets après la tentative.
class _LoginState extends State<LoginScreen> {
  // Séparer le matricule du mot de passe et du secret POS.
  final fields = List.generate(3, (_) => TextEditingController());
  // Ne pas conserver le code après la connexion.
  final activation = TextEditingController();
  // Empêcher deux connexions en parallèle.
  bool busy = false;

  // Libérer les contrôleurs avec l’écran.
  @override
  // Ne rien persister dans les préférences.
  void dispose() {
    // Libérer chaque saisie.
    for (final field in fields) {
      // Retirer les écouteurs.
      field.dispose();
    }
    // Terminer le cycle de vie.
    activation.dispose();
    super.dispose();
  }

  // Valider le compte via Laravel.
  Future<void> connect() async {
    // Refuser une demande vide.
    if (fields.any((f) => f.text.trim().isEmpty)) {
      // Afficher le contrôle local.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complétez les trois champs.')),
      );
      // Éviter un appel inutile.
      return;
    }
    // Bloquer le bouton pendant la requête.
    setState(() => busy = true);
    // Limiter la durée de vie des preuves à la session.
    final api = AgentApi(
      fields.first.text.trim().toUpperCase(),
      fields.last.text.trim(),
    );
    // Ne jamais ouvrir l’accueil en cas de refus.
    try {
      // Vérifier le mot de passe auprès du serveur.
      await api.login(fields[1].text, activation.text.trim());
      // Ignorer les réponses tardives.
      if (!mounted) return;
      // Donner accès au registre de cette unité.
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          // Permettre le retour après impression.
          settings: const RouteSettings(name: '/agent'),
          // Transmettre uniquement le client authentifié.
          builder: (_) => HomeScreen(api),
        ),
      );
    } on ApiFailure catch (error) {
      // Présenter seulement l’erreur contrôlée.
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      // Nettoyer les deux champs sensibles.
      if (mounted) {
        // Supprimer le mot de passe.
        fields[1].clear();
        // Supprimer le secret du formulaire.
        fields.last.clear();
        // Oublier le code temporaire.
        activation.clear();
        // Autoriser une nouvelle tentative.
        setState(() => busy = false);
      }
    }
  }

  // Afficher le formulaire E-01.
  @override
  // Rester utilisable avec le clavier ouvert.
  Widget build(BuildContext context) => Scaffold(
    // Présenter l’étape en cours.
    appBar: const AgentBar('Connexion agent', 'E-01'),
    // Adapter le formulaire aux écrans étroits.
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Identifier NZILA et le périmètre du test.
        Text('NZILA', style: heading.copyWith(color: navy, fontSize: 38)),
        // Préciser la source des identifiants.
        const AgentNote(
          'Base de test • Utilisez les identifiants de votre unité.',
        ),
        // Construire les champs dans l’ordre attendu.
        for (var i = 0; i < fields.length; i++)
          // Séparer les saisies.
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: TextField(
              // Conserver la valeur le temps du formulaire.
              controller: fields[i],
              // Masquer les deux secrets.
              obscureText: i != 0,
              // Ne pas proposer de correction automatique.
              autocorrect: false,
              // Éviter les suggestions du clavier.
              enableSuggestions: false,
              // Bloquer les changements pendant la connexion.
              enabled: !busy,
              // Identifier chaque preuve demandée.
              decoration: InputDecoration(
                labelText: ['Matricule', 'Mot de passe', 'Clé du POS'][i],
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        // Ne jamais demander une activation pour le simulateur USB.
        if (apiOrigin != localOrigin)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: TextField(
              controller: activation,
              enabled: !busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Code d’activation du terminal',
                helperText: 'Première connexion ou renouvellement uniquement',
                border: OutlineInputBorder(),
              ),
            ),
          ),
      ],
    ),
    // Déclencher la connexion explicite.
    bottomNavigationBar: AgentFooter(
      busy ? 'Connexion…' : 'Se connecter',
      busy ? null : connect,
    ),
  );
}
