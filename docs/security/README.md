# Limites du socle

Sanctum est installé avec sa migration et HasApiTokens. La connexion Flutter reste locale et fictive. Aucun jeton serveur ne circule. À l’intégration, stocker les jetons côté Android via Keystore, imposer expiration, révocation, limites Redis par identité et IP et autorisation par ressource. Horizon reste inaccessible via Nginx.

Avant toute émission ou paiement, exiger une clé d’idempotence par acteur et opération, contrainte unique PostgreSQL, empreinte de requête, transaction et résultat rejouable. Enregistrer acteur, référence, action, date UTC et identifiant de corrélation sans données sensibles. Exiger la preuve serveur du paiement, la signature du corps brut, la fenêtre temporelle et la déduplication des événements selon le contrat du fournisseur. Ces flux sont réservés aux phases métier.
