// Présenter les contrôles de terrain.
import 'package:flutter/material.dart';
// Conserver la session active.
import 'package:nzila/data/agent_api.dart';
// Démarrer la vérification documentaire.
import 'package:nzila/features/control/document_screen.dart';
// Afficher les montants de la base.
import 'package:nzila/features/notices/offence.dart';
// Relire les tickets historiques.
import 'package:nzila/features/notices/ticket.dart';
// Déclencher une réimpression marquée.
import 'package:nzila/features/printing/print_result_screen.dart';
// Préserver la charte de l’accueil.
import 'package:nzila/theme/agent_theme.dart';
// Réutiliser les composants du parcours.
import 'package:nzila/widgets/agent_widgets.dart';

// E-02 restitue les seules verbalisations de l’agent connecté.
class HomeScreen extends StatefulWidget {
  // Recevoir le client authentifié.
  const HomeScreen(this.api, {super.key});
  // Ne conserver aucun dossier statique.
  final AgentApi api;
  // Gérer la pagination locale.
  @override
  // Initialiser le tableau de bord.
  State<HomeScreen> createState() => _HomeState();
}

// Recharger la liste au retour du contrôle.
class _HomeState extends State<HomeScreen> {
  // Commencer par les avis récents.
  int page = 1;
  // Charger une page de vingt avis.
  late Future<Data> result = widget.api.call('fines?page=1');
  // Éviter plusieurs impressions simultanées.
  bool busy = false;

  // Changer de page ou rafraîchir la première.
  void load(int n) => setState(() {
    // Mémoriser la page demandée.
    page = n;
    // Réinterroger le serveur.
    result = widget.api.call('fines?page=$n');
  });

  // Utiliser une copie de l’original stocké sur le serveur.
  Future<void> copy(String id) async {
    // Empêcher les doubles pressions.
    setState(() => busy = true);
    // Attendre la vérification des autorisations.
    try {
      // Récupérer les prix historiques du dossier.
      final ticket = await widget.api.call('fines/$id');
      // Ne pas naviguer après fermeture.
      if (!mounted) return;
      // Indiquer explicitement le duplicata.
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder:
              (_) => PrintResultScreen(
                reference: id,
                body: printBody(ticket),
                api: widget.api,
                duplicate: true,
              ),
        ),
      );
    } on ApiFailure catch (e) {
      // Signaler une impossibilité de relecture.
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      // Libérer la commande.
      if (mounted) setState(() => busy = false);
    }
  }

  // Révoquer le jeton avant de rendre la main au terminal.
  Future<void> logout() async {
    // Ne pas lancer deux demandes.
    setState(() => busy = true);
    // Informer si la révocation n’a pas pu être confirmée.
    try {
      // Fermer la session individuelle.
      await widget.api.call('agent/session', logout: true);
    } on ApiFailure {
      // Détruire tout de même la session locale en quittant l’écran.
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Session locale fermée. Révocation distante non confirmée.',
            ),
          ),
        );
      }
    }
    // Retrouver E-01.
    if (mounted) Navigator.pop(context);
  }

  // Composer le tableau de bord en fonction du serveur.
  @override
  // Éviter un retour sans déconnexion explicite.
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      // Identifier le tableau de bord.
      appBar: const AgentBar('Accueil agent', 'E-02'),
      // Afficher les lignes sans compteur inventé.
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Afficher l’identité du compte connecté.
          ListTile(
            title: Text(widget.api.agent, style: heading),
            subtitle: const Text('Registre de test'),
            trailing: IconButton(
              onPressed: busy ? null : logout,
              icon: const Icon(Icons.logout),
              tooltip: 'Déconnexion',
            ),
          ),
          // Autoriser une nouvelle vérification de documents.
          AgentButton(
            'Nouvelle verbalisation',
            busy
                ? null
                : () async {
                  // Conserver le nom de route pour les retours depuis E-09.
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => DocumentScreen(widget.api),
                    ),
                  );
                  // Relire les données au retour.
                  if (mounted) load(1);
                },
          ),
          // Rafraîchir aussi après une interruption du réseau.
          ListTile(
            title: const Text('Mes avis', style: heading),
            trailing: IconButton(
              onPressed: () => load(1),
              icon: const Icon(Icons.refresh),
              tooltip: 'Actualiser',
            ),
          ),
          // Distinguer attente, erreur et absence d’avis.
          FutureBuilder<Data>(
            future: result,
            builder: (context, snapshot) {
              // Ne pas afficher une ancienne page pendant le chargement.
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              // Montrer une erreur de service contrôlée.
              if (snapshot.hasError) return AgentNote('${snapshot.error}');
              // Lire les lignes de la page.
              final data = snapshot.requireData;
              // Afficher la liste autorisée.
              return Column(
                children: [
                  // Signaler que la base est vide pour cet agent.
                  if (data['total'] == 0)
                    const AgentNote('Aucun avis enregistré.'),
                  // Proposer une réimpression par avis.
                  for (final row in (data['items'] as List).cast<Data>())
                    // Distinguer le duplicata de l’émission originale.
                    Card(
                      child: ListTile(
                        title: Text('N° ${row['ticket_no']} • ${row['plate']}'),
                        subtitle: Text(cdf(row['total'] as int)),
                        trailing: IconButton(
                          tooltip: 'Imprimer un duplicata',
                          icon: const Icon(Icons.print_outlined),
                          onPressed:
                              busy ? null : () => copy(row['id'] as String),
                        ),
                      ),
                    ),
                  // Permettre la consultation des avis anciens.
                  Wrap(
                    children: [
                      // Revenir vers les plus récents.
                      if (page > 1)
                        TextButton(
                          onPressed: () => load(page - 1),
                          child: const Text('Précédents'),
                        ),
                      // Aller à la page suivante.
                      if (page < (data['last_page'] as int))
                        TextButton(
                          onPressed: () => load(page + 1),
                          child: const Text('Suivants'),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}
