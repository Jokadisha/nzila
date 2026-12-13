class Offence {
  const Offence(
    this.code,
    this.label,
    this.amount, {
    this.requiresApproval = false,
  });
  final String code, label, amount;
  final bool requiresApproval;
}

const catalogue = [
  Offence('INF-001', 'Excès de vitesse (palier 1)', '30 000 FC'),
  Offence('INF-002', 'Feu rouge non respecté', '60 000 FC'),
  Offence(
    'INF-003',
    'Défaut d’assurance valide',
    '80 000 FC',
    requiresApproval: true,
  ),
  Offence('INF-004', 'Stationnement interdit', '25 000 FC'),
  Offence('INF-005', 'Usage du téléphone au volant', '40 000 FC'),
  Offence('INF-006', 'Défaut de port de ceinture', '20 000 FC'),
  Offence('INF-007', 'Contrôle technique expiré', '50 000 FC'),
];
