"""Simulate a single local POS. Read the provisioned credentials from stdin."""
# Utiliser le client HTTP standard sans dépendance supplémentaire.
import http.client
# Lire et produire les corps JSON.
import json
# Accéder au flux entrant et au port facultatif.
import sys

# Lire en mémoire les identifiants transmis par Artisan.
account = json.load(sys.stdin)
# Choisir le port local de Nginx ou celui fourni au lancement.
port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
# Préparer les en-têtes communs aux appels.
headers = {
    # Demander les erreurs et réponses au format JSON.
    "Accept": "application/json",
    # Indiquer le format du formulaire de connexion.
    "Content-Type": "application/json",
    # Retirer le secret POS du formulaire pour le transmettre séparément.
    "X-Demo-POS": account.pop("pos"),
}


# Vérifier le statut HTTP attendu à chaque étape.
def request(method, expected, body=None):
    # Limiter le test à la machine locale avec un délai de dix secondes.
    connection = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    # Garantir la fermeture même si le serveur répond mal.
    try:
        # Appeler uniquement le parcours de simulation E-01.
        connection.request(method, "/api/v1/demo/agent/session", body, headers)
        # Lire le statut et les en-têtes.
        response = connection.getresponse()
        # Repérer une réponse différente du scénario prévu.
        if response.status != expected:
            # Signaler la méthode et le statut sans révéler les secrets.
            raise SystemExit(f"{method} HTTP {response.status} (attendu {expected})")
        # Décoder le contenu uniquement en cas de succès avec données.
        return json.load(response) if expected == 200 else None
    # Libérer la connexion quel que soit le résultat.
    finally:
        # Fermer le canal HTTP.
        connection.close()


# Échanger les identifiants fictifs contre un jeton.
session = request("POST", 200, json.dumps(account))
# Contrôler le marqueur explicite de simulation.
if session.get("demo") is not True:
    # Interrompre le test si le contexte est inattendu.
    raise SystemExit("Réponse de simulation attendue")
# Joindre le jeton aux requêtes suivantes.
headers["Authorization"] = "Bearer " + session["token"]
# Prévoir la déconnexion même si le profil est incorrect.
try:
    # Comparer le profil retourné au compte simulé.
    if request("GET", 200)["data"] != {"demo": True, "matricule": account["matricule"]}:
        # Refuser un autre profil ou des champs supplémentaires.
        raise SystemExit("Profil inattendu")
# Terminer systématiquement la session ouverte.
finally:
    # Révoquer le jeton et exiger une réponse sans contenu.
    request("DELETE", 204)
# Vérifier que le jeton révoqué ne permet plus la lecture.
request("GET", 401)
# Confirmer le scénario sans afficher les identifiants.
print("Simulation réussie — connexion, profil, déconnexion et refus du jeton révoqué.")
