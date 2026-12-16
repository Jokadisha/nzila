<?php

use Illuminate\Foundation\Application; // Point de démarrage du framework.
use Illuminate\Http\Request; // Requête HTTP reçue par Laravel.

// Mesurer la durée depuis le démarrage du processus.
define('LARAVEL_START', microtime(true));

// Détecter une maintenance avant tout démarrage de Laravel.
if (file_exists($maintenance = __DIR__.'/../storage/framework/maintenance.php')) {
    // Servir la réponse de maintenance préconstruite.
    require $maintenance;
}

// Charger les classes installées par Composer.
require __DIR__.'/../vendor/autoload.php';

// Charger les routes et les contrôles HTTP de NZILA.
/** @var Application $app */
$app = require_once __DIR__.'/../bootstrap/app.php';

// Transmettre la requête entrante au noyau HTTP.
$app->handleRequest(Request::capture());
