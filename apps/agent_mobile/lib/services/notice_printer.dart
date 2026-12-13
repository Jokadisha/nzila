import 'package:flutter/services.dart';

class NoticePrinter {
  static const channel = MethodChannel('cd.nzila.agent/print');
  static Future<String> submit(String reference, String body, bool copy) async {
    final id = await channel.invokeMethod<String>('print', {
      'reference': reference,
      'body': body,
      'copy': copy,
    });
    if (id == null) throw StateError('Aucun travail créé.');
    return id;
  }

  static Future<String> status(String id) async =>
      await channel.invokeMethod<String>('status', id) ?? 'unknown';
}
