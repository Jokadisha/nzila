import 'package:flutter/foundation.dart';

enum Status {
  due('À payer'),
  appealed('Contestée'),
  paid('Payée'),
  cancelled('Annulée');

  const Status(this.label);
  final String label;
}

String fc(int amount) =>
    '${amount ~/ 1000} ${(amount % 1000).toString().padLeft(3, '0')} FC';

class Fine extends ChangeNotifier {
  Fine(String id, this.label, this.amount, this.date, this._status)
    : reference = 'NZ-KIN-2026-$id';
  final String reference, label, date;
  final int amount;
  Status _status;
  Status get status => _status;
  int get total => amount + 1000;
  String? method, reason, explanation;
  DateTime? submitted;
  Uint8List? evidence;
  void attach(Uint8List bytes) {
    evidence = bytes;
    notifyListeners();
  }

  void appeal(String choice, String text, Uint8List? bytes) {
    if (status != Status.due || text.trim().isEmpty) return;
    reason = choice;
    explanation = text.trim();
    evidence = bytes;
    _status = Status.appealed;
    submitted = DateTime.now();
    notifyListeners();
  }

  void simulatePayment(String choice) {
    if (status != Status.due) return;
    method = choice;
    submitted = DateTime.now();
    _status = Status.paid;
    notifyListeners();
  }
}

List<Fine> demoFines() => [
  Fine(
    '000087',
    'Usage du téléphone au volant',
    40000,
    '03/09/2026 15:42',
    Status.due,
  ),
  Fine('000109', 'Excès de vitesse', 30000, '12/10/2026', Status.appealed),
  Fine(
    '000052',
    'Défaut de port de ceinture',
    20000,
    '14/06/2026',
    Status.paid,
  ),
  Fine(
    '000031',
    'Stationnement interdit',
    25000,
    '02/04/2026',
    Status.cancelled,
  ),
];
