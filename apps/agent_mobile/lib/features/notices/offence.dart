// Utiliser le contrat de l’API.
import 'package:nzila/data/agent_api.dart';

// Une ligne tarifée par le serveur, en francs entiers.
class Offence {
  // Lire les trois champs de la ligne enregistrée.
  Offence(Data item)
    // Conserver le code stable.
    : code = item['code'] as String,
      // Préserver le libellé historique.
      label = item['label'] as String,
      // Écarter toute conversion flottante.
      amount = item['amount'] as int;
  // Identifiants lisibles par l’agent.
  final String code, label;
  // Prix exact en CDF.
  final int amount;
  // Conserver le contrôle existant pour l’assurance.
  bool get requiresApproval => code == 'INF-003';
}

// Formater les montants sans conversion de devise.
String cdf(int value) {
  // Grouper les chiffres par milliers.
  final groups = value.toString().replaceAllMapped(
    // Positionner les séparateurs depuis la droite.
    RegExp(r'(\d)(?=(\d{3})+$)'),
    // Conserver le chiffre avant chaque espace.
    (m) => '${m[1]} ',
  );
  // Indiquer explicitement la devise.
  return '$groups CDF';
}
