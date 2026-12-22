// Décoder uniquement le contrat JSON retourné par Laravel.
import 'dart:convert';
// Utiliser le client HTTP avec validation TLS du système.
import 'dart:io';
// Produire une clé indépendante par émission ou impression.
import 'dart:math';

// Représenter les champs d’une réponse JSON.
typedef Data = Map<String, dynamic>;

// Préserver le parcours USB lorsque la cible distante est absente.
const localOrigin = 'http://127.0.0.1:8080';

// Choisir le serveur au moment de construire l’application.
const apiOrigin = String.fromEnvironment(
  'NZILA_API_ORIGIN',
  defaultValue: localOrigin,
);

// Construire une URL sans jamais autoriser le transport distant en clair.
Uri agentEndpoint(String origin, String path) {
  // Autoriser une origine seule sans chemin, secret ni paramètres.
  final domain = RegExp(r'^https://[a-zA-Z0-9.-]+(:[0-9]{1,5})?/?$');
  // Valider avant de transmettre le mot de passe ou la clé du POS.
  if (origin != localOrigin && !domain.hasMatch(origin)) {
    // Ne jamais revenir silencieusement au serveur de développement.
    throw const ApiFailure(
      'Adresse NZILA invalide. Utilisez une origine HTTPS sans chemin.',
    );
  }
  // Vérifier également la plage du port.
  final base = Uri.tryParse(origin);
  // Refuser les ports hors plage.
  if (base == null || base.host.isEmpty || base.port < 1 || base.port > 65535) {
    // Fournir une erreur exploitable sans révéler de secret.
    throw const ApiFailure('Hôte ou port NZILA invalide.');
  }
  // Conserver les préfixes Laravel de la recette.
  final route = path == 'agent/session' ? path : 'exercise/$path';
  // Garder les paramètres de pagination dans la requête.
  return base.resolve('/api/v1/demo/$route');
}

// Conserver les preuves en mémoire le temps de la session.
class AgentApi {
  // Associer chaque instance à son terminal.
  AgentApi(this.agent, this._pos);
  // Afficher le matricule connecté.
  final String agent;
  // Ne jamais journaliser le secret du POS.
  final String _pos;
  // Révoquer ce jeton lors de la déconnexion.
  String _token = '';

  // Produire un UUID v4 conforme aux clés acceptées par Laravel.
  static String key() {
    // Prendre les octets dans le générateur sécurisé du système.
    final random = Random.secure();
    // Réserver les 128 bits de l’identifiant.
    final bytes = List.generate(16, (_) => random.nextInt(256));
    // Positionner la version 4.
    bytes[6] = (bytes[6] & 15) | 64;
    // Positionner le variant RFC.
    bytes[8] = (bytes[8] & 63) | 128;
    // Préserver les octets commençant par zéro.
    final h = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
    // Séparer les cinq groupes attendus.
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  // Envoyer le mot de passe une seule fois.
  Future<void> login(String password) async {
    // Utiliser la route POS dédiée.
    final account = await call(
      'agent/session',
      body: {
        // Identifier le compte préaffecté.
        'matricule': agent,
        // Ne conserver aucune copie du mot de passe dans le client.
        'password': password,
      },
    );
    // Utiliser le jeton Sanctum remis par Laravel.
    _token = account['token'] as String;
  }

  // Les paramètres métier passent par le corps JSON.
  Future<Data> call(
    String path, {
    Data? body,
    String? key,
    bool logout = false,
  }) async {
    // Contrôler la destination avant toute connexion.
    final uri = agentEndpoint(apiOrigin, path);
    // Isoler chaque requête pour fermer la connexion après une erreur.
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    // Fermer le client même lors d’un délai dépassé.
    try {
      // Choisir la méthode selon la commande.
      final method =
          logout
              ? 'DELETE'
              : body == null
              ? 'GET'
              : 'POST';
      // Initialiser une requête sans redirection de secrets.
      final request = await client.openUrl(method, uri);
      // Interdire tout changement d’hôte.
      request.followRedirects = false;
      // Présenter le terminal individuel.
      request.headers.set('X-Demo-POS', _pos);
      // Authentifier les opérations après la connexion.
      if (_token.isNotEmpty) {
        request.headers.set('Authorization', 'Bearer $_token');
      }
      // Conserver la même clé en cas de reprise.
      if (key != null) request.headers.set('Idempotency-Key', key);
      // Encoder les libellés accentués en UTF-8.
      request.headers.contentType = ContentType.json;
      // Envoyer uniquement les données fournies.
      if (body != null) request.add(utf8.encode(jsonEncode(body)));
      // Attendre la réponse avec un délai borné.
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      // Limiter aussi l’attente du corps de réponse.
      final text = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 10));
      // Une déconnexion réussie ne renvoie aucun contenu.
      if (logout && [204, 401].contains(response.statusCode)) {
        // Oublier la session locale.
        _token = '';
        // Conserver le type de retour commun.
        return {};
      }
      // Ne pas afficher les messages internes du serveur.
      if (response.statusCode != 200) {
        // Guider la correction sans révéler les secrets.
        throw ApiFailure(switch (response.statusCode) {
          // Refuser un identifiant incorrect ou expiré.
          401 => 'Identifiants refusés ou session expirée.',
          // Refuser une action non autorisée.
          403 => 'Accès refusé. Vérifiez le terminal et les autorisations.',
          // Une recherche invalide ne retourne aucune identité.
          404 =>
            'Dossier introuvable. Vérifiez les documents et le serveur de test.',
          // Ne pas transformer un conflit en nouvel avis.
          409 => 'Conflit de reprise. Consultez les avis enregistrés.',
          // Signaler le refus des champs envoyés.
          422 => 'Données refusées. Vérifiez les champs.',
          // Respecter la limite de tentatives.
          429 => 'Trop de tentatives. Patientez une minute.',
          // Masquer les erreurs internes.
          _ => 'Service indisponible. Réessayez.',
        });
      }
      // Accepter uniquement le périmètre d’essai explicitement identifié.
      final envelope = jsonDecode(text) as Data;
      // Éviter toute émission sur une plateforme inconnue.
      if (envelope['demo'] != true) {
        throw const ApiFailure('Serveur de test attendu.');
      }
      // Extraire la ressource ou la réponse de connexion.
      return (envelope['data'] ?? envelope) as Data;
    } on ApiFailure {
      // Préserver le message métier contrôlé.
      rethrow;
    } catch (_) {
      // Aucun retour à des données codées en dur.
      throw const ApiFailure(
        apiOrigin == localOrigin
            ? 'Serveur inaccessible. Vérifiez le câble USB et adb reverse.'
            : 'Serveur inaccessible. Vérifiez le réseau privé et le certificat HTTPS.',
      );
    } finally {
      // Arrêter aussi les requêtes ayant dépassé le délai.
      client.close(force: true);
    }
  }
}

// Transporter un message utilisable dans l’interface.
class ApiFailure implements Exception {
  // Conserver uniquement une explication publique.
  const ApiFailure(this.message);
  // Afficher le motif sans contenu réseau.
  final String message;
  // Adapter les erreurs aux widgets Flutter.
  @override
  // Exclure les traces techniques.
  String toString() => message;
}
