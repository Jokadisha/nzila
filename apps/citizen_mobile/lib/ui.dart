import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme.dart';

class CitizenBar extends StatelessWidget implements PreferredSizeWidget {
  const CitizenBar(this.title, this.code, {this.showBack = false, super.key});
  final String title, code;
  final bool showBack;
  @override
  Size get preferredSize => const Size.fromHeight(50);
  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: navy,
    foregroundColor: Colors.white,
    automaticallyImplyLeading: showBack,
    systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: navy,
      systemNavigationBarColor: canvas,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    title: Text(title, style: heading.copyWith(fontSize: 18)),
    actions: [
      Container(
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xff2a4d75),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(code, style: mono.copyWith(fontSize: 11)),
      ),
    ],
  );
}

class Panel extends StatelessWidget {
  const Panel(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: edge),
      borderRadius: BorderRadius.circular(15),
    ),
    child: child,
  );
}

class InfoLine extends StatelessWidget {
  const InfoLine(this.label, this.value, {super.key});
  final String label;
  final Widget value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(flex: 4, child: Text(label)),
        const SizedBox(width: 8),
        Flexible(flex: 6, child: value),
      ],
    ),
  );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, this.onPressed, {super.key});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: navy,
      minimumSize: const Size.fromHeight(49),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: onPressed,
    child: Text(label),
  );
}

void open(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
void home(BuildContext context) =>
    Navigator.popUntil(context, (route) => route.isFirst);
const gap = SizedBox(height: 12);
const small = TextStyle(color: muted, fontSize: 12);
Widget tag(String text) {
  final (bg, fg) = switch (text) {
    'À payer' => (0xfffcefc9, 0xff8a5a00),
    'Payée' => (0xffddf3e8, 0xff17744a),
    'Annulée' => (0xfff5f7fa, 0xff586579),
    _ => (0xffdceafa, 0xff125cbe),
  };
  return Container(
    decoration: BoxDecoration(
      color: Color(bg),
      borderRadius: BorderRadius.circular(20),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    child: Text(
      text,
      style: TextStyle(
        color: Color(fg),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

Widget card(List<Widget> items) => Panel(
  Column(crossAxisAlignment: CrossAxisAlignment.start, children: items),
);
Widget line(String title, String value) =>
    InfoLine(title, Text(value, textAlign: TextAlign.end));
Widget stage(
  String label,
  String detail, {
  bool current = false,
  bool future = false,
}) => Padding(
  padding: const EdgeInsets.only(top: 9),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        radius: 8,
        backgroundColor:
            future
                ? edge
                : current
                ? navy
                : const Color(0xff17744a),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: future ? muted : ink,
              ),
            ),
            if (detail.isNotEmpty) Text(detail, style: small),
          ],
        ),
      ),
    ],
  ),
);
Widget note(String text) => Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(
    color: const Color(0xfff5f7fa),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Text(text, style: const TextStyle(fontSize: 13)),
);
Widget choice(
  String title,
  String selected,
  VoidCallback select, {
  String? subtitle,
}) {
  final active = selected == title;
  return Semantics(
    selected: active,
    button: true,
    child: InkWell(
      onTap: select,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: active ? const Color(0xffe7eff8) : Colors.white,
          border: Border.all(
            color: active ? navy : edge,
            width: active ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              active ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 16,
              color: navy,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null) Text(subtitle, style: small),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class PageFrame extends StatelessWidget {
  const PageFrame(
    this.number,
    this.title,
    this.items, {
    this.actions = const [],
    super.key,
  });
  final int number;
  final String title;
  final List<Widget> items, actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: CitizenBar(
      title,
      'U-0$number',
      showBack: number != 1 && number != 9,
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in items) ...[item, gap],
          ],
        ),
      ),
    ),
    bottomNavigationBar:
        actions.isEmpty
            ? null
            : ColoredBox(
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final action in actions) ...[
                        if (action != actions.first) const SizedBox(height: 8),
                        action,
                      ],
                    ],
                  ),
                ),
              ),
            ),
  );
}
