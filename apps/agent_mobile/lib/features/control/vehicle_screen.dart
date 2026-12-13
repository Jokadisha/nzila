import 'package:nzila/features/control/driver_screen.dart';
import 'package:flutter/material.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/widgets/agent_widgets.dart';

class VehicleScreen extends StatefulWidget {
  const VehicleScreen({
    this.permit = 'KIN-0045821',
    this.permitStatus = 'Non vérifié',
    super.key,
  });
  final String permit, permitStatus;
  @override
  State<VehicleScreen> createState() => _VehicleScreenState();
}

class _VehicleScreenState extends State<VehicleScreen> {
  String plate = '2417 BD 01';
  bool found = true;
  String? message;
  void search() => setState(() {
    final key = plate.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    found = key == '2417BD01';
    message =
        found
            ? null
            : key.isEmpty
            ? 'Saisissez la plaque.'
            : 'Aucun véhicule trouvé dans le registre simulé.';
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Recherche véhicule', 'E-04', showBack: true),
    bottomNavigationBar:
        found
            ? AgentFooter(
              'Voir la fiche conducteur',
              () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder:
                      (_) => DriverScreen(
                        permit: widget.permit,
                        status: widget.permitStatus,
                      ),
                ),
              ),
            )
            : null,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AgentInput(
            'Plaque d’immatriculation',
            plate,
            (v) => setState(() {
              plate = v;
              found = false;
              message = null;
            }),
          ),
          const SizedBox(height: 12),
          AgentButton('Rechercher le véhicule', search),
          if (message != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(message!)),
          if (found) ...const [
            SizedBox(height: 12),
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Véhicule', style: heading),
                  InfoLine('Plaque', Text('2417 BD 01', style: mono)),
                  InfoLine('Modèle', Text('Toyota Hilux, blanc')),
                  InfoLine('Source', Text('Registre véhicules (simulé)')),
                  InfoLine(
                    'Consulté le',
                    Text('02/12/2026 09:15', style: mono),
                  ),
                  InfoLine('Fiabilité', BadgeText('Source officielle')),
                ],
              ),
            ),
            SizedBox(height: 12),
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Propriétaire enregistré', style: heading),
                  InfoLine('Nom', Text('Éliane Tshimanga')),
                  InfoLine('Nature', Text('Personne physique')),
                  InfoLine('Identifiant', Text('Pièce d’identité •••• 4471')),
                ],
              ),
            ),
            SizedBox(height: 12),
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Comparaison conducteur / propriétaire', style: heading),
                  SizedBox(height: 10),
                  Text(
                    'Personnes différentes. Deux profils destinataires, tracés séparément. Le propriétaire n’est pas déclaré débiteur du seul fait de sa propriété.',
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Comparaison par numéro de pièce, jamais par ressemblance de noms.',
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
