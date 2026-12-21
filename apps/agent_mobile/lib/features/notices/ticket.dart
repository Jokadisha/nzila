// Transformer les champs du serveur sans composer de HTML.
import 'dart:convert';
// Construire un ticket unique pour l’écran et l’impression.
import 'package:flutter/material.dart';
// Utiliser les données de l’avis confirmé.
import 'package:nzila/data/agent_api.dart';
// Afficher les montants dans la même devise.
import 'package:nzila/features/notices/offence.dart';
// Préserver les polices embarquées.
import 'package:nzila/theme/agent_theme.dart';

// Encoder le numéro de ticket en Code 39 numérique, sans données personnelles.
String bars(String number) {
  // Largeurs des neuf éléments par chiffre, puis caractère début et fin.
  const patterns = [
    '111221211',
    '211211112',
    '112211112',
    '212211111',
    '111221112',
    '211221111',
    '112221111',
    '111211212',
    '211211211',
    '112211211',
    '121121211',
  ];
  // Encadrer les chiffres par le caractère de synchronisation.
  final symbols = [10, ...number.split('').map(int.parse), 10];
  // Conserver une zone blanche de dix modules à chaque extrémité.
  final bits = StringBuffer('0000000000');
  // Alterner cinq barres et quatre espaces par symbole.
  for (final symbol in symbols) {
    // Décoder chaque largeur étroite ou large.
    for (var i = 0; i < 9; i++) {
      // Les éléments pairs sont imprimés à l’encre noire.
      bits.write((i.isEven ? '1' : '0') * int.parse(patterns[symbol][i]));
    }
    // Séparer les symboles d’un module.
    bits.write('0');
  }
  // Terminer la zone de silence.
  return '${bits}000000000';
}

// Sérialiser le ticket complet après confirmation uniquement.
String printBody(Data ticket) {
  // Utiliser le numéro attribué par PostgreSQL.
  final serial = ticket['ticket_no'].toString().padLeft(8, '0');
  // Construire le document structuré sans interpréter les saisies.
  return jsonEncode({
    // Référence lisible sous les barres.
    'serial': serial,
    // Code scannable généré à partir du numéro réel.
    'bars': bars(serial),
    // Horodatage du serveur converti à Kinshasa.
    'date': localDate(ticket['created_at'] as String),
    // Agent authentifié par le POS.
    'agent': ticket['matricule'],
    // Pièces associées au contrôle.
    'license': ticket['license'],
    // Plaque autorisée par le serveur.
    'plate': ticket['plate'],
    // Ne rien inventer sur les avis antérieurs.
    'location': ticket['location'] ?? 'Non renseigné',
    // Imprimer une ligne par tarif historique.
    'lines': [
      for (final line in (ticket['items'] as List).cast<Data>().map(
        Offence.new,
      ))
        [line.code, line.label, cdf(line.amount)],
    ],
    // Ne pas remplacer le total confirmé par le calcul du client.
    'total': cdf(ticket['total'] as int),
  });
}

// Convertir la date UTC en heure de Kinshasa pour le ticket.
String localDate(String raw) {
  // Kinshasa utilise UTC+1.
  final parsed = DateTime.parse(raw);
  // Les dates SQL sans suffixe sont stockées en UTC.
  final utc = parsed.isUtc ? parsed : DateTime.parse('${raw}Z');
  // Présenter le même instant sur tous les terminaux.
  final d = utc.add(const Duration(hours: 1));
  // Aligner les composantes sur deux chiffres.
  String two(int n) => n.toString().padLeft(2, '0');
  // Distinguer la date et l’heure sur le papier.
  return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
}

// Dessiner les dents du papier sur les bords du reçu.
class PaperEdge extends CustomClipper<Path> {
  // Construire le contour indépendamment de la longueur du ticket.
  @override
  // Adapter les dents à la largeur réelle.
  Path getClip(Size size) {
    // Partir du coin supérieur gauche.
    final path = Path();
    // Découper les crans du bord supérieur.
    for (double x = 0; x < size.width; x += 10) {
      // Garder un pas régulier de dix pixels.
      path.lineTo(x + 5, 4);
      // Remonter sur le bord.
      path.lineTo(x + 10, 0);
    }
    // Descendre vers le bord inférieur.
    path.lineTo(size.width, size.height);
    // Parcourir le bas du reçu dans le sens opposé.
    for (double x = size.width; x > 0; x -= 10) {
      // Découper le bord inférieur.
      path.lineTo(x - 5, size.height - 4);
      // Revenir au bas de la feuille.
      path.lineTo(x - 10, size.height);
    }
    // Fermer le contour.
    return path..close();
  }

  // Les dimensions déterminent seules le contour.
  @override
  // Réutiliser le tracé à dimensions identiques.
  bool shouldReclip(PaperEdge oldClipper) => false;
}

// Présenter deux colonnes même sur une largeur réduite.
class TicketLine extends StatelessWidget {
  // Distinguer le total des lignes ordinaires.
  const TicketLine(this.left, this.right, {this.bold = false, super.key});
  // Description et valeur alignée.
  final String left, right;
  // Renforcer la hiérarchie des montants.
  final bool bold;
  // Composer une ligne adaptable.
  @override
  // Autoriser le retour à la ligne des descriptions longues.
  Widget build(BuildContext context) => Padding(
    // Aérer les lignes sans gaspiller le papier.
    padding: const EdgeInsets.symmetric(vertical: 5),
    // Aligner les montants à droite.
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Allouer les libellés à la colonne gauche.
        Expanded(child: Text(left, style: bold ? heading : null)),
        // Éviter que les deux valeurs se touchent.
        const SizedBox(width: 8),
        // Préserver la lisibilité des nombres.
        Flexible(
          child: Text(
            right,
            textAlign: TextAlign.right,
            style: mono.copyWith(
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    ),
  );
}
