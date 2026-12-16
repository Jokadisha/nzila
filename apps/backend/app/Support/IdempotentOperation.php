<?php

namespace App\Support; // Regroupement des classes du module Support.

use Closure; // Fonction transmise au traitement suivant.
use Illuminate\Support\Facades\Context; // Métadonnées partagées avec les journaux.
use Illuminate\Support\Facades\DB; // Exécution des requêtes SQL et transactions.
use Illuminate\Support\Str; // Utilitaires de génération et de validation des chaînes.
use InvalidArgumentException; // Erreur de contrat à l’entrée du service.
use Symfony\Component\HttpKernel\Exception\ConflictHttpException; // Refus HTTP 409 des reprises incompatibles.

// Exécution unique d’une écriture PostgreSQL malgré les reprises réseau.
final class IdempotentOperation
{
    /**
     * Retourner la référence de la première écriture validée.
     * Appeler après autorisation. Utiliser la même connexion SQL et
     * l’UUID fourni. Garder les appels externes hors de la transaction.
     *
     * @param  Closure(string): void  $write
     */
    public function run(int $actorId, string $operation, string $key, string $canonicalPayload, Closure $write): string
    {
        // Exiger une clé UUID et un nom d’action de longueur bornée.
        if (! Str::isUuid($key) || ! preg_match('/^[a-z][a-z0-9_.]{0,79}$/D', $operation)) {
            // Refuser la demande avant toute écriture.
            throw new InvalidArgumentException('Invalid operation or idempotency key.');
        }

        // Définir les trois éléments de la contrainte d’unicité.
        $scope = [
            // Isoler les reprises de chaque utilisateur.
            'actor_id' => $actorId,
            // Permettre de réutiliser une clé pour une autre action.
            'operation' => $operation,
            // Normaliser la casse avant de protéger la clé par empreinte.
            'key_hash' => hash('sha256', strtolower($key)),
        ];
        // Comparer les corps sans stocker leurs données en clair.
        $hash = hash_hmac('sha256', $canonicalPayload, app('encrypter')->getKey());

        // Annuler ensemble le reçu et l’écriture si le traitement échoue.
        return DB::transaction(function () use ($scope, $hash, $write): string {
            // Proposer une référence pour une nouvelle opération.
            $reference = (string) Str::uuid();
            // Préparer l’accès à la table des reçus.
            $receipts = DB::table('operation_receipts');
            // Une insertion concurrente attend la validation ou l’annulation de la première.
            // Laisser PostgreSQL arbitrer les insertions concurrentes.
            if ($receipts->insertOrIgnore($scope + [
                // Associer le reçu à la référence de la ressource.
                'reference' => $reference,
                // Conserver la trace initiale ou générer un UUID hors HTTP.
                'request_id' => Context::get('request_id') ?? (string) Str::uuid(),
                // Mémoriser l’empreinte pour contrôler les reprises.
                'payload_hash' => $hash,
            ])) {
                // Exécuter l’écriture seulement si la réservation a réussi.
                $write($reference);

                // Renvoyer la référence de la nouvelle ressource.
                return $reference;
            }

            // Relire le reçu déjà validé par la transaction gagnante.
            $receipt = $receipts->where($scope)->firstOrFail();
            // Détecter une clé réutilisée avec un autre contenu.
            if (! hash_equals($receipt->payload_hash, $hash)) {
                // Bloquer cette modification avec le statut 409.
                throw new ConflictHttpException;
            }

            // Rejouer le résultat initial sans faire une nouvelle écriture.
            return $receipt->reference;
        });
    }
}
