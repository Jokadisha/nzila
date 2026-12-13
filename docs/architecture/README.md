# Monolithe modulaire

Android regroupe auth, home, control, history, notices et printing dans lib/features. Les écrans gardent leur état local. Le canal cd.nzila.agent/print délègue à Android. Les applications futures restent vides.

Nginx ne publie que les deux sondes. PHP-FPM exécute Laravel. Les routes sont dans routes/api.php et le contrôle des dépendances dans app/Support. Horizon supervise les workers Redis et le scheduler déclenche horizon:snapshot toutes les cinq minutes.

Les futurs modules app/Domain seront créés à la première règle validée. Auth, Users et Agents porteront les identités. Drivers, Vehicles et Licenses traiteront le contrôle. Offenses et Fines géreront la qualification et les avis. Payments, Appeals, Complaints, Notifications et Audit conserveront chacun leurs responsabilités. Utiliser directement Eloquent lorsque suffisant. [Décision](../adr/0001-monorepo.md).
