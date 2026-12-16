<?php

use App\Providers\AppServiceProvider; // Initialisation des services propres à NZILA.

// Lister les fournisseurs propres à NZILA.
return [
    // Activer notamment la limitation des connexions.
    AppServiceProvider::class,
];
