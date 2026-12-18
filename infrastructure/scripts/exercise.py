"""Recette isolée sur une pile locale jetable, sans afficher les secrets."""
import http.client  # Contacter uniquement le serveur local.
import json  # Lire les réponses des deux canaux.
import os  # Choisir le mode local de test.
import subprocess  # Piloter la console distincte.
import uuid  # Produire les clés de reprise.

# Limiter les deux modes au poste local.
port = int(os.getenv("NZILA_PORT", "8080"))
# Utiliser le service Compose par défaut.
prefix = [] if os.getenv("NZILA_NATIVE_TEST") == "1" else ["docker", "compose", "exec", "-T", "nzila-app"]


# Ne jamais écrire les secrets de la console dans les journaux.
def artisan(*args):
    # Exiger le succès de la commande sans passer par un shell.
    return subprocess.check_output(prefix + ["php", "artisan", *args], text=True).strip()


# Envoyer une requête et vérifier explicitement son statut.
def api(path, headers=None, body=None, expected=200, method=None, key=None):
    # Isoler les sessions et éviter les redirections.
    client = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    # Utiliser une clé différente sauf reprise explicite.
    h = {"Content-Type": "application/json", "Accept": "application/json", "Idempotency-Key": key or str(uuid.uuid4()), **(headers or {})}
    # Déterminer le verbe depuis la présence d’un corps.
    verb = method or ("POST" if body is not None else "GET")
    # Choisir le canal agent ou le périmètre d’exercice.
    url = "/api/v1/demo/" + (path if path == "agent/session" else "exercise/" + path)
    # Fermer le client même en cas d’échec.
    try:
        # Transmettre le formulaire sans paramètres sensibles en URL.
        client.request(verb, url, json.dumps(body) if body is not None else None, h)
        # Recevoir les en-têtes avant toute interprétation.
        r = client.getresponse()
        # Refuser les réponses inattendues, même avec Python optimisé.
        if r.status != expected:
            # Fournir seulement le statut et la référence de diagnostic.
            raise RuntimeError((verb, path, r.status, expected, r.getheader("X-Request-ID")))
        # Les refus ne doivent fournir aucune donnée métier.
        if expected != 200:
            # Ne pas propager le contenu des erreurs.
            return None
        # Décoder le contrat de succès.
        result = json.load(r)
        # Détecter toute confusion avec une application réelle.
        if result.get("demo") is not True:
            # Ne pas poursuivre sur une réponse non identifiée.
            raise RuntimeError("Marqueur de simulation absent")
        # Compatibilité avec le contrat E-01.
        return result.get("data", result)
    finally:
        # Libérer le canal local.
        client.close()


# Obtenir un jeton pour chaque profil sans afficher le code local.
def connect(account):
    # Le POS possède un protocole de connexion individuel.
    if "pos" in account:
        # Présenter le secret du terminal hors du corps.
        headers = {"X-Demo-POS": account["pos"]}
        # Conserver la connexion E-01 existante.
        result = api("agent/session", headers, {k: account[k] for k in ("matricule", "password")})
    else:
        # Lire un code neuf par console locale.
        body = {"email": account["email"], "otp": artisan("nzila:otp", account["email"])}
        # Exiger aussi le mot de passe pour les administrateurs.
        if "password" in account:
            # Ne jamais l’afficher.
            body["password"] = account["password"]
        # Ouvrir la session hors POS.
        result = api("session", body=body)
        # Préparer les prochains appels.
        headers = {}
    # Garder le jeton uniquement en mémoire.
    return dict(headers, Authorization="Bearer " + result["token"])


# Vérifier les valeurs sans imprimer de contenu potentiellement sensible.
def check(condition):
    # Arrêter immédiatement sur une incohérence métier.
    if not condition:
        # Laisser la pile identifier la ligne de contrôle.
        raise RuntimeError("Résultat de simulation inattendu")


# Créer deux territoires indépendants.
accounts = json.loads(artisan("nzila:exercise"))["accounts"]
# Utiliser un superviseur externe pour contrôler le cloisonnement.
outside = json.loads(artisan("nzila:exercise"))["accounts"]
# Ouvrir les sessions de tous les rôles du scénario.
s = {name: connect(account) for name, account in accounts.items()}
# Vérifier les droits de chaque profil, sans mot de passe dans les réponses.
for name, headers in s.items():
    # Les deux titulaires partagent le même type de profil.
    check(api("profile", headers)["role"] == ("citizen" if name == "citizen2" else name))
# Lire les services techniques sans accès aux avis.
check(api("health", s["technical"])["ready"])
# Refuser les données opérationnelles au support.
api("fines", s["support"], expected=403)
# Vérifier le catalogue fictif et la liste des affectations.
check(len(api("offenses", s["functional"])["items"]) == 2)
# Compter les douze profils et les deux titulaires.
check(api("members", s["super_admin"])["total"] == 14)
# Utiliser le titulaire préaffecté.
agent = s["agent"]
# Extraire uniquement les documents utiles au contrôle.
pair = {k: accounts["citizen"][k] for k in ("license", "plate")}
# Refuser une recherche par la seule plaque.
api("controls", agent, {"plate": pair["plate"]}, 422)
# Établir le compteur avant émission.
check(api("controls", agent, pair)["previous"] == 0)
# Présenter deux lignes et vérifier le prix calculé côté serveur.
body = dict(pair, codes=["TEST-A", "TEST-B"])
# Refuser les montants imposés par le mobile.
api("fines", agent, dict(body, total=1), 422)
# Contrôler la reprise d’une émission après perte réseau.
key = str(uuid.uuid4())
# Conserver la référence initiale.
fine = api("fines", agent, body, key=key)["reference"]
# Une nouvelle tentative doit retourner exactement la même référence.
check(api("fines", agent, body, key=key)["reference"] == fine)
# Refuser une reprise avec un contenu modifié.
api("fines", agent, dict(body, codes=["TEST-A"]), 409, key=key)
# Compter un seul avis malgré les deux lignes.
check(api("controls", agent, pair)["previous"] == 1)
# Isoler les territoires et les titulaires.
for restricted in [connect(outside["supervisor"]), s["citizen2"]]:
    # Interdire les listes et compteurs d’autres périmètres.
    check(api("fines", restricted)["total"] == 0)
# Vérifier la visibilité dans les trois espaces.
for role in ["agent", "citizen", "supervisor"]:
    # Contrôler le montant et les deux lignes figées.
    row = api("fines", s[role])["items"][0]
    # Comparer les références entre clients.
    check(row["id"] == fine and row["total"] == 350 and len(row["items"]) == 2)
# Simuler un échec d’impression puis une reprise.
for outcome in ["failed", "printed"]:
    # Les deux traces concernent le même avis.
    api(f"fines/{fine}/prints", agent, {"result": outcome})
# Refuser un tiers même en possession de la référence.
api(f"fines/{fine}/payments", s["citizen2"], {}, 404)
# Aucun agent ne peut confirmer ou initier le paiement.
api(f"fines/{fine}/payments", agent, {}, 403)
# Créer une intention depuis le compte habilité.
payment = api(f"fines/{fine}/payments", s["citizen"], {})["reference"]
# Bloquer les nouveaux paiements sur le même avis.
api(f"fines/{fine}/payments", s["citizen"], {}, 409)
# Confirmer l’absence de règlement avant intervention du simulateur.
check(api("payments", s["finance"])["items"][0]["confirmed_at"] is None)
# Rejouer le signal de confirmation depuis la console.
for _ in range(2):
    # L’opération répétée doit rester sans effet supplémentaire.
    artisan("nzila:simulate-payment", payment)
# Contrôler les agrégats financiers.
check(api("summary", s["director"])["simulated_paid"] == 350)
# Déposer deux demandes indépendantes sans décision finale.
for kind, reason, role in [("appeals", "identity", "reviewer"), ("complaints", "conduct", "inspector")]:
    # Lier la demande à l’avis du titulaire.
    case = api(f"fines/{fine}/{kind}", s["citizen"], {"reason": reason})["reference"]
    # Refuser tout accès de l’agent.
    api(kind, agent, expected=403)
    # Vérifier l’acheminement au bon service.
    check(api(kind, s[role])["items"][0]["id"] == case)
    # Réserver le dossier à son instructeur.
    api(f"{kind}/{case}/assignments", s[role], {})
    # Interdire une seconde attribution.
    api(f"{kind}/{case}/assignments", s[role], {}, 409)
# Le décisionnaire ne peut consulter de signalements.
api("complaints", s["decision"], expected=403)
# Les deux dossiers restent ouverts en instruction.
check(all(c["in_review"] for c in api("cases", s["citizen"])["items"]))
# Une émission, une confirmation et deux événements par dossier.
check(api("notifications", s["citizen"])["total"] == 6)
# Vérifier le journal d’audit paginé.
check(api("audit?page=1", s["auditor"])["total"] > 0)
# Fermer la session du titulaire.
api("session", s["citizen"], method="DELETE")
# Le jeton révoqué ne doit plus donner accès aux avis.
api("fines", s["citizen"], expected=401)
# Relever les identifiants depuis le périmètre administratif autorisé.
unit = api("profile", s["super_admin"])["unit"]["code"]
# Repérer le compte du seul terminal de cet exercice.
uid = next(str(m["user_id"]) for m in api("members", s["super_admin"])["items"] if m["role"] == "agent")
# Suspendre le compte avant la prochaine utilisation du POS.
artisan("nzila:access", unit, uid, "suspend")
# Le jeton déjà délivré ne doit plus fonctionner.
api("fines", agent, expected=401)
# Réactiver sans restaurer la session.
artisan("nzila:access", unit, uid, "activate")
# Une authentification neuve reste obligatoire.
api("fines", agent, expected=401)
# Vérifier la reprise sur le même terminal.
check(api("fines", connect(accounts["agent"]))["total"] == 1)
# Confirmer le résultat sans coordonnées ni jetons.
print("Recette réussie — 12 profils, deux titulaires, deux territoires et paiement fictif.")
