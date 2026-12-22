// Tester les destinations sans envoyer d’identifiants.
import 'package:flutter_test/flutter_test.dart';
// Charger le constructeur utilisé par le client réel.
import 'package:nzila/data/agent_api.dart';

// Documenter les seules origines admises.
void main() {
  // Vérifier que le débogage local reste disponible.
  test('Connexion USB', () {
    // Garder le préfixe de session.
    expect(
      agentEndpoint(localOrigin, 'agent/session').toString(),
      'http://127.0.0.1:8080/api/v1/demo/agent/session',
    );
  });
  // Vérifier la pagination sur un domaine privé.
  test('HTTPS avec ou sans barre finale', () {
    // Accepter les deux formes usuelles.
    for (final suffix in ['', '/']) {
      // Préserver le port et les paramètres de liste.
      expect(
        agentEndpoint(
          'https://nzila.example:8443$suffix',
          'fines?page=2',
        ).toString(),
        'https://nzila.example:8443/api/v1/demo/exercise/fines?page=2',
      );
    }
  });
  // Ne jamais accepter une configuration ambiguë ou non chiffrée.
  test('Refus avant envoi des secrets', () {
    // Inclure les erreurs fréquentes de configuration.
    for (final origin in [
      'http://nzila.example',
      'https://a.example/api',
      'https://user@nzila.example',
      'https://a.example?x=1',
      'https://a.example:99999',
      '',
    ]) {
      // Signaler l’erreur à l’agent.
      expect(
        () => agentEndpoint(origin, 'agent/session'),
        throwsA(isA<ApiFailure>()),
      );
    }
  });
}
