"""Simulate a single local POS. Read the provisioned credentials from stdin."""
import http.client
import json
import sys

account = json.load(sys.stdin)
port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
headers = {
    "Accept": "application/json",
    "Content-Type": "application/json",
    "X-Demo-POS": account.pop("pos"),
}


def request(method, expected, body=None):
    connection = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    try:
        connection.request(method, "/api/v1/demo/agent/session", body, headers)
        response = connection.getresponse()
        if response.status != expected:
            raise SystemExit(f"{method} HTTP {response.status} (attendu {expected})")
        return json.load(response) if expected == 200 else None
    finally:
        connection.close()


session = request("POST", 200, json.dumps(account))
if session.get("demo") is not True:
    raise SystemExit("Réponse de simulation attendue")
headers["Authorization"] = "Bearer " + session["token"]
try:
    if request("GET", 200)["data"] != {"demo": True, "matricule": account["matricule"]}:
        raise SystemExit("Profil inattendu")
finally:
    request("DELETE", 204)
request("GET", 401)
print("Simulation réussie — connexion, profil, déconnexion et refus du jeton révoqué.")
