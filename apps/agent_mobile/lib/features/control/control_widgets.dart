// Décoder uniquement la photo fournie par le registre local.
import 'dart:convert';
// Utiliser les composants graphiques du terminal.
import 'package:flutter/material.dart';
// Lire le contrat JSON du contrôle.
import 'package:nzila/data/agent_api.dart';
// Utiliser les couleurs communes aux écrans agent.
import 'package:nzila/theme/agent_theme.dart';
// Réutiliser les panneaux existants.
import 'package:nzila/widgets/agent_widgets.dart';

// Distinguer une valeur absente d’une réponse négative.
String value(Object? raw) =>
    raw == null || raw.toString().trim().isEmpty
        ? 'Non renseigné'
        : raw.toString();
// Afficher les dates civiles sans conversion de fuseau.
String date(Object? raw) =>
    raw == null
        ? 'Non renseignée'
        : raw.toString().split('T').first.split('-').reversed.join('/');

// Donner une présentation uniforme aux sections des trois écrans.
class Section extends StatelessWidget {
  // Séparer les libellés des valeurs de la base.
  const Section(this.title, this.fields, {super.key});
  // Titre de la section.
  final String title;
  // Champs à afficher dans l’ordre de lecture.
  final Map<String, Object?> fields;
  // Prévoir la largeur des petits terminaux.
  @override
  // Présenter les données sans troncature.
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mettre en évidence le titre.
          Text(title, style: heading.copyWith(color: navy, fontSize: 16)),
          // Accepter les noms longs et les références.
          for (final entry in fields.entries)
            InfoLine(
              entry.key,
              Text(value(entry.value), textAlign: TextAlign.end),
            ),
        ],
      ),
    ),
  );
}

// Montrer le portrait s’il existe et un indicateur explicite sinon.
class Holder extends StatelessWidget {
  // Conserver les attributs du seul permis recherché.
  const Holder(this.identity, {super.key});
  // Données personnelles minimales.
  final Data identity;
  // Rendre les données manquantes visibles à l’agent.
  Widget get missing => const Column(
    children: [
      Icon(Icons.person_outline, size: 38, color: navy),
      Text('Sans photo', style: TextStyle(fontSize: 11)),
    ],
  );
  // Décoder localement sans requête vers une plateforme tierce.
  Widget portrait() {
    // Ne jamais inventer de portrait.
    final raw = identity['photo_base64'];
    // Borner la taille des données décodées.
    if (raw is! String || raw.isEmpty || raw.length > 1500000) {
      return missing;
    }
    // Accepter un document sans photo exploitable.
    try {
      // Redimensionner la photo pour une lecture sur POS.
      return Image.memory(
        base64Decode(raw),
        width: 78,
        height: 98,
        cacheWidth: 200,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stack) => missing,
      );
    } on FormatException {
      // Ne pas interrompre le contrôle si le contenu est mal formé.
      return missing;
    }
  }

  // Composer le bloc commun à E-03 et E-05.
  @override
  // Garder les données d’état civil près du portrait.
  Widget build(BuildContext context) => Column(
    children: [
      // Marquer la provenance des dossiers fictifs.
      Panel(
        Row(
          children: [
            portrait(),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ne pas confondre titulaire et propriétaire.
                  const Text(
                    'Titulaire du permis · Test',
                    style: TextStyle(color: muted),
                  ),
                  // Respecter l’ordre local des noms.
                  Text(
                    [
                      identity['surname'],
                      identity['postname'],
                      identity['firstname'],
                    ].map(value).join(' '),
                    style: heading.copyWith(fontSize: 19, color: navy),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Détailler chaque champ pour faciliter la comparaison.
      Section('Identification', {
        'Nom': identity['surname'],
        'Post-nom': identity['postname'],
        'Prénom': identity['firstname'],
        'Né(e) le': date(identity['birth_date']),
        'Lieu de naissance': identity['birth_place'],
        'Nationalité': identity['nationality'],
      }),
    ],
  );
}

// Partager la recherche et invalider le résultat dès que la saisie change.
class Lookup extends StatefulWidget {
  // Configurer la recherche pour un seul type de document.
  const Lookup({
    super.key,
    required this.label,
    required this.hint,
    required this.normalize,
    required this.load,
    required this.display,
    required this.next,
    required this.continueLabel,
    this.contextLabel,
  });
  // Libellé accessible du document.
  final String label;
  // Exemple du format attendu.
  final String hint;
  // Contexte du permis déjà vérifié.
  final String? contextLabel;
  // Bouton de confirmation après examen des données.
  final String continueLabel;
  // Ne lancer une requête que sur une saisie complète.
  final String? Function(String) normalize;
  // Demander la projection protégée.
  final Future<Data> Function(String) load;
  // Afficher le résultat avant de permettre la navigation.
  final Widget Function(Data) display;
  // Construire la page suivante avec ce résultat exact.
  final Widget Function(Data) next;
  // Initialiser une recherche vide.
  @override
  // Isoler les requêtes de chaque écran.
  State<Lookup> createState() => _LookupState();
}

// Garder le dernier résultat cohérent avec la saisie.
class _LookupState extends State<Lookup> {
  // Dernière référence normalisée.
  String? query;
  // Ne conserver le résultat que pendant le contrôle.
  Data? result;
  // Présenter un message récupérable.
  String? error;
  // Empêcher un ancien appel de remplacer une nouvelle saisie.
  int version = 0;
  // Signaler la recherche en cours.
  bool busy = false;
  // Lancer la vérification une fois la valeur complète.
  Future<void> search(String input) async {
    // Ignorer les réponses tardives après correction.
    final request = ++version;
    // Invalider immédiatement la fiche précédente.
    setState(() {
      result = null;
      error = null;
      query = widget.normalize(input);
      busy = query != null;
    });
    // Laisser la saisie incomplète sans requête.
    if (query == null) {
      return;
    }
    // Interroger le serveur avec le document normalisé.
    try {
      // Attendre le résultat de cette seule recherche.
      final data = await widget.load(query!);
      // Ignorer les écrans déjà quittés.
      if (mounted && version == request) {
        setState(() => result = data);
      }
    } on ApiFailure catch (e) {
      // Conserver le champ pour permettre une nouvelle saisie.
      if (mounted && version == request) {
        setState(() => error = e.message);
      }
    } finally {
      // N’éteindre que le chargement courant.
      if (mounted && version == request) {
        setState(() => busy = false);
      }
    }
  }

  // Afficher saisie, résultat puis action explicite.
  @override
  // Ne jamais naviguer automatiquement après une réponse HTTP.
  Widget build(BuildContext context) => Column(
    children: [
      // Conserver le bouton en bas de l’écran.
      Expanded(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Rappeler le permis en E-04.
            if (widget.contextLabel != null) AgentNote(widget.contextLabel!),
            // Éviter toute suggestion de numéro déjà saisi.
            TextField(
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              onChanged: search,
              decoration: InputDecoration(
                labelText: widget.label,
                hintText: widget.hint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            // Guider l’agent tant que le format reste incomplet.
            if (query == null) AgentNote('Format attendu • ${widget.hint}'),
            // Réserver une séparation avant la fiche.
            const SizedBox(height: 14),
            // Afficher une progression discrète.
            if (busy) const LinearProgressIndicator(),
            // Rendre le motif de refus visible.
            if (error != null) AgentNote(error!),
            // Ne jamais afficher de données locales de substitution.
            if (result != null) widget.display(result!),
          ],
        ),
      ),
      // Autoriser une reprise manuelle après refus.
      AgentFooter(
        result != null
            ? widget.continueLabel
            : busy
            ? 'Recherche…'
            : 'Rechercher',
        busy || query == null
            ? null
            : result == null
            ? () => search(query!)
            : () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => widget.next(result!)),
            ),
      ),
    ],
  );
}
