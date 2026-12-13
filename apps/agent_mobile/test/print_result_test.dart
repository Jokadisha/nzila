import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nzila/features/printing/print_result_screen.dart';
import 'package:nzila/features/printing/notice_printer.dart';

void main() {
  testWidgets(
    'Annulation, nouvelle tentative et duplicata gardent le même avis',
    (tester) async {
      final calls = <MethodCall>[];
      var status = 'cancelled';
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(NoticePrinter.channel, (call) async {
        if (call.method == 'print') {
          calls.add(call);
          return 'job';
        }
        return status;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(NoticePrinter.channel, null),
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: PrintResultScreen(reference: 'NZ-TEST', body: 'Avis A'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Impression annulée'), findsOneWidget);
      status = 'completed';
      await tester.tap(find.text('Nouvelle tentative'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicata'));
      await tester.pumpAndSettle();
      expect(calls.map((c) => c.arguments['copy']), [false, false, true]);
      expect(
        calls.every(
          (c) =>
              c.arguments['reference'] == 'NZ-TEST' &&
              c.arguments['body'] == 'Avis A',
        ),
        isTrue,
      );
    },
  );
}
