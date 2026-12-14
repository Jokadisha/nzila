import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../ui.dart';

class Evidence extends StatefulWidget {
  const Evidence(this.onPicked, {super.key});
  final ValueChanged<Uint8List> onPicked;
  @override
  State<Evidence> createState() => _EvidenceState();
}

class _EvidenceState extends State<Evidence> {
  bool busy = false;
  String message = 'Photo ou PDF, 5 Mo maximum';
  Future<void> select() async {
    setState(() => busy = true);
    try {
      final bytes = await const MethodChannel(
        'cd.nzila.citizen/evidence',
      ).invokeMethod<Uint8List>('select');
      if (mounted && bytes != null) {
        widget.onPicked(bytes);
        message = 'Justificatif joint localement';
      }
    } on PlatformException {
      message = 'Choisissez un JPEG, PNG ou PDF de 5 Mo maximum.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      OutlinedButton(
        onPressed: busy ? null : select,
        child: const Text('Ajouter un justificatif'),
      ),
      Text(message, style: small),
    ],
  );
}
