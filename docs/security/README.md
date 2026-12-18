# Limites du socle

Le [démonstrateur isolé](../api/exercice.md) ajoute les permissions par unité, le second facteur simulé et les traces de test. Les limites ci-dessous concernent les clients mobiles et les futurs flux réels.

Sanctum est installé avec sa migration et HasApiTokens. La connexion Flutter reste locale et fictive. Aucun jeton serveur ne circule. À l’intégration, stocker les jetons côté Android via Keystore, imposer expiration, révocation, limites Redis par identité et IP et autorisation par ressource. Horizon reste inaccessible via Nginx.

Avant toute émission ou paiement, exiger une clé d’idempotence par acteur et opération, contrainte unique PostgreSQL, empreinte de requête, transaction et résultat rejouable. Enregistrer acteur, référence, action, date UTC et identifiant de corrélation sans données sensibles. Exiger la preuve serveur du paiement, la signature du corps brut, la fenêtre temporelle et la déduplication des événements selon le contrat du fournisseur. Ces flux sont réservés aux phases métier.

## Écritures idempotentes

Le service interne IdempotentOperation réserve une référence UUID dans la même
transaction PostgreSQL que l’écriture. Vérifier les droits avant chaque appel,
y compris les reprises. Fournir l’acteur authentifié, une action constante,
la clé UUID du client et les données validées sérialisées de façon canonique.
La fonction reçoit la référence à utiliser pour la ressource et doit se limiter
à la même connexion SQL. Reporter les échanges externes après validation.
Une reprise renvoie la référence initiale. Recharger la ressource sous contrôle
des droits. Une charge différente pour la même clé entraîne HTTP 409.
Le reçu ne stocke ni clé brute ni corps, seulement leurs empreintes. Le HMAC
dépend de la clé applicative. Prévoir la gestion des anciennes clés avant
rotation, sinon une reprise antérieure renverra 409. Ne pas supprimer les
reçus en production. Cette table ne remplace pas le journal d’audit.
Aucune route financière ou de verbalisation n’est encore ouverte.
