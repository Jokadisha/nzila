# NZILA · Administration React

La vue est disponible sur http://127.0.0.1:8080/admin dans le profil Docker de développement avec NZILA_DEMO=true. Laravel sert le point de montage HTML et les deux ressources compilées par esbuild. Les composants dans apps/backend/resources/admin lisent l’API de la même origine. Aucune dépendance Blade, aucun secret embarqué, aucun serveur Node nécessaire en exploitation locale.

## Windows avec le registre Agent

Depuis la racine de cette branche, dans PowerShell avec Docker Desktop démarré, exécuter les étapes ci-dessous. Conserver le même compte Windows et le même projet Docker pour retrouver les avis.

~~~powershell
# Démarrer ou reconstruire la pile locale avec le registre Agent.
.\infrastructure\scripts\agent-test.ps1
# Sélectionner les mêmes volumes et les mêmes variables que le script.
$options = @('compose','--env-file',"$env:LOCALAPPDATA\NzilaAgentTest\agent.env",'-f','docker-compose.yml','-p','nzila-agent-test')
# Ouvrir le portail de recette.
Start-Process 'http://127.0.0.1:8080/admin'
~~~

Si le mot de passe du superviseur est inconnu, la commande suivante **remplace son mot de passe et révoque ses sessions et codes existants**. La lancer une seule fois dans la console d’administration locale. Elle ne modifie ni le profil agent, ni les dossiers. Conserver le résultat en privé dans un gestionnaire de mots de passe.

~~~powershell
# Renouveler uniquement le compte superviseur de NZILA AGENT TEST.
docker @options exec -T nzila-app php artisan nzila:admin-reset supervisor
~~~

Renseigner email et password dans la première vue. Dans une autre console PowerShell ouverte dans le même dossier, demander le second facteur.

~~~powershell
# Sélectionner la même instance dans cette nouvelle console.
$options = @('compose','--env-file',"$env:LOCALAPPDATA\NzilaAgentTest\agent.env",'-f','docker-compose.yml','-p','nzila-agent-test')
# Saisir le courriel du profil administratif.
$email = Read-Host 'Adresse du compte'
# Remettre le code uniquement à l’utilisateur autorisé.
docker @options exec -T nzila-app php artisan nzila:otp $email
~~~

Saisir les huit chiffres sous trois minutes. Chaque code est à usage unique. Le jeton Sanctum reste en mémoire, expire au bout de trente minutes et est révoqué à la déconnexion. Le rechargement de la page impose une nouvelle connexion. Le second facteur local est réservé aux tests.

## Recette par rôle

| Profil | Opérations |
| --- | --- |
| supervisor | Synthèse, historique des contraventions, affectations |
| super_admin | Affectations et journal d’audit |
| director | Agrégats uniquement |
| finance | Synthèse et paiements de test en lecture |
| functional | Catalogue des infractions |
| reviewer | Consultation et prise en instruction des contestations |
| inspector | Consultation et prise en instruction des signalements |
| decision | Consultation des contestations |
| auditor | Synthèse et audit |
| technical, support | Disponibilité des services |

Après émission d’un avis sur le téléphone dans la même unité, cliquer sur Actualiser. Ouvrir sa fiche pour vérifier la plaque, le permis, les lignes et le total. Le filtre porte sur la page courante. Le graphique compte séparément les émissions et les confirmations de test, sur sept jours à Kinshasa. Imprimer utilise la boîte de dialogue du navigateur. Les rôles mobiles restent exclus.

La maquette ne confère aucun droit. Aucune clôture, validation d’officier, confirmation financière, administration des terminaux, écriture de rôle ou modification du catalogue n’est proposée. Les registres globaux de conducteurs et véhicules, notifications administratives, paramètres et rapprochement bancaire nécessitent encore des contrats et autorisations dédiés.

## Développement

Dans apps/backend/resources/admin, exécuter npm ci, npm test puis npm run build avec Node 24. Les fichiers dist sont générés hors Git. Reconstruire la pile après changement. Le pipeline vérifie les ressources via Nginx, puis les droits, les sessions et la synthèse via Laravel. Aucun déploiement en production.
