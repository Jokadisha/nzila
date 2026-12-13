import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nzila/theme/agent_theme.dart';

class AgentBar extends StatelessWidget implements PreferredSizeWidget {
  const AgentBar(this.title, this.code, {this.showBack = false, super.key});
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

class BadgeText extends StatelessWidget {
  const BadgeText(
    this.label, {
    this.warning = false,
    this.neutral = false,
    super.key,
  });
  final String label;
  final bool warning, neutral;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color:
          neutral
              ? const Color(0xfff5f7fa)
              : warning
              ? const Color(0xfffcefc9)
              : const Color(0xffddf3e8),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color:
            neutral
                ? const Color(0xff586579)
                : warning
                ? const Color(0xff8a5a00)
                : const Color(0xff17744a),
      ),
    ),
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

class AgentButton extends StatelessWidget {
  const AgentButton(this.label, this.onPressed, {super.key});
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

class AgentInput extends StatelessWidget {
  const AgentInput(this.label, this.initial, this.onChanged, {super.key});
  final String label, initial;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 5),
      TextFormField(
        initialValue: initial,
        onChanged: onChanged,
        style: mono,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    ],
  );
}

class AgentFooter extends StatelessWidget {
  const AgentFooter(this.label, this.onPressed, {super.key});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: AgentButton(label, onPressed),
      ),
    ),
  );
}

class AgentNote extends StatelessWidget {
  const AgentNote(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xfff5f7fa),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(text, style: const TextStyle(color: muted, fontSize: 13)),
  );
}
