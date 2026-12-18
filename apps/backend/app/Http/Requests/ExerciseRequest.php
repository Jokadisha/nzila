<?php

namespace App\Http\Requests; // Valider les entrées de la simulation.

use Illuminate\Foundation\Http\FormRequest; // Refuser les formulaires incorrects avant le domaine.

// Construire des règles distinctes par ressource.
final class ExerciseRequest extends FormRequest
{
    // Extraire l’action uniquement depuis le nom de route.
    public function operation(): string
    {
        // Supprimer le préfixe commun aux opérations.
        return substr((string) $this->route()?->getName(), 9);
    }

    // Remplacer toute clé envoyée dans le corps par la valeur HTTP.
    protected function prepareForValidation(): void
    {
        // Donner priorité à la clé du client dans les en-têtes.
        $this->merge(['key' => $this->header('Idempotency-Key')]);
    }

    /** @return array<string,string> */
    public function rules(): array
    {
        // Exiger la paire complète même pour la consultation.
        $pair = ['license' => 'required|string|size:12', 'plate' => 'required|string|size:12'];
        // Exiger une référence distincte par opération métier.
        $key = ['key' => 'required|uuid'];

        // Limiter les motifs aux choix fictifs sans champ libre.
        return match ($this->operation()) {
            // Le mot de passe est ensuite obligatoire pour les profils administratifs.
            'login' => ['email' => 'required|string|email|max:150', 'otp' => 'required|string|regex:/^[0-9]{8}$/D', 'password' => 'sometimes|string|max:72'],
            // Vérifier un couple de documents.
            'lookup' => $pair,
            // Interdire les codes répétés et les montants fournis par le client.
            'issue' => $key + $pair + ['codes' => 'required|array|list|min:1|max:10', 'codes.*' => 'required|string|distinct|max:32', 'total' => 'prohibited', 'amount' => 'prohibited'],
            // Distinguer le résultat de l’impression de l’émission.
            'print' => $key + ['result' => 'required|in:printed,failed,unknown'],
            // Demander une simple intention sans preuve financière côté mobile.
            'pay' => $key + ['amount' => 'prohibited', 'status' => 'prohibited', 'confirmed_at' => 'prohibited'],
            // Encadrer les motifs de contestation.
            'appeal' => $key + ['reason' => 'required|in:identity,classification'],
            // Éviter les données libres dans les plaintes de démonstration.
            'complaint' => $key + ['reason' => 'required|in:conduct,informal_payment'],
            // L’instructeur est toujours déduit du jeton.
            'claim_appeal','claim_complaint' => $key,
            // Borner le numéro de page des lectures.
            default => ['page' => 'sometimes|integer|min:1|max:10000'],
        };
    }
}
