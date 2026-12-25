<?php

namespace App\Http\Requests; // Regroupement des classes du module Requests.

use Illuminate\Foundation\Http\FormRequest; // Validation du formulaire avant le contrôleur.

// Validation des identifiants du formulaire E-01.
final class DemoLoginRequest extends FormRequest
{
    // Déclarer les formats acceptés par le simulateur.
    /** @return array<string, list<string>> */
    public function rules(): array
    {
        // Définir les contrôles appliqués avant la connexion.
        return [
            // Exiger le préfixe fictif et huit caractères alphanumériques majuscules.
            'matricule' => ['required', 'string', 'regex:/^DEMO-[A-Z0-9]{8}$/D'],
            // N’accepter le code que sous sa forme décimale exacte.
            'activation' => ['sometimes', 'string', 'regex:/^[0-9]{10}$/D'],
            // Limiter la longueur du mot de passe soumis.
            'password' => ['required', 'string', 'max:72'],
        ];
    }
}
