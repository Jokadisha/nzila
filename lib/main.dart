import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const navy = Color(0xff12355b);
const canvas = Color(0xffedf0f4);
const ink = Color(0xff0f1b2d);
const muted = Color(0xff586579);
const edge = Color(0xffd6dde6);
const heading = TextStyle(fontFamily: 'Archivo', fontWeight: FontWeight.w800);
const mono = TextStyle(fontFamily: 'PlexMono');

void main() => runApp(const NzilaApp());

class NzilaApp extends StatelessWidget {
  const NzilaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NZILA Agent',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: navy),
      scaffoldBackgroundColor: canvas,
      fontFamily: 'PlexSans',
      textTheme: ThemeData.light().textTheme.apply(
        fontFamily: 'PlexSans',
        bodyColor: ink,
        displayColor: ink,
      ),
    ),
    home: const LoginScreen(),
  );
}

class AgentBar extends StatelessWidget implements PreferredSizeWidget {
  const AgentBar(this.title, this.code, {super.key});
  final String title, code;
  @override
  Size get preferredSize => const Size.fromHeight(50);
  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: navy,
    foregroundColor: Colors.white,
    automaticallyImplyLeading: false,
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
  const BadgeText(this.label, {this.warning = false, super.key});
  final String label;
  final bool warning;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: warning ? const Color(0xfffcefc9) : const Color(0xffddf3e8),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: warning ? const Color(0xff8a5a00) : const Color(0xff17744a),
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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  void connect() {
    if (form.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
      );
    }
  }

  Widget field(
    String label,
    String initial,
    String expected, {
    bool numeric = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: edge),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
        const SizedBox(height: 5),
        TextFormField(
          initialValue: initial,
          style: mono.copyWith(fontSize: 15),
          autocorrect: false,
          keyboardType: numeric ? TextInputType.number : TextInputType.text,
          textInputAction:
              numeric ? TextInputAction.done : TextInputAction.next,
          onFieldSubmitted: numeric ? (_) => connect() : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.all(12),
            border: border,
            enabledBorder: border,
          ),
          validator:
              (v) =>
                  (v ?? '').replaceAll(' ', '') == expected
                      ? null
                      : numeric
                      ? 'Code de démonstration incorrect.'
                      : 'Identifiant de démonstration incorrect.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Connexion agent', 'E-01'),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      'NZILA',
                      style: heading.copyWith(fontSize: 28, color: navy),
                    ),
                  ),
                  const Center(
                    child: Text(
                      'Terminal POS-0427 · Unité Gombe-Centre',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ),
                  const SizedBox(height: 20),
                  field('Identifiant professionnel', 'A-0213', 'A-0213'),
                  const SizedBox(height: 12),
                  field(
                    'Code de sécurité (envoyé sur le terminal)',
                    '482 913',
                    '482913',
                    numeric: true,
                  ),
                  const SizedBox(height: 12),
                  const Panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Statut du compte', style: heading),
                        InfoLine('Compte', BadgeText('Actif')),
                        InfoLine('Agent', Text('Rachel Kabamba')),
                        InfoLine('Zone autorisée', Text('Gombe, Lingwala')),
                        InfoLine(
                          'Version',
                          Text('NZILA-Agent 0.1 (démo)', style: mono),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xfff5f7fa),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'En cas d’échecs répétés, contactez votre superviseur.',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: FilledButton(
              onPressed: connect,
              style: FilledButton.styleFrom(
                backgroundColor: navy,
                minimumSize: const Size(0, 49),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Se connecter',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  static const modules = [
    ('Nouvelle verbalisation', 'Contrôle, qualification, avis'),
    ('Rechercher un véhicule', 'Par plaque d’immatriculation'),
    ('Antécédents', 'Conducteur et véhicule'),
    ('Synchronisation', '3 dossiers à envoyer au serveur'),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgentBar('Accueil agent', 'E-02'),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bonjour Rachel', style: heading.copyWith(fontSize: 18)),
                  const Text(
                    'Gombe-Centre · POS-0427',
                    style: TextStyle(fontSize: 13, color: muted),
                  ),
                ],
              ),
              const BadgeText('1 en attente de sync', warning: true),
            ],
          ),
          for (final (title, description) in modules)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(color: edge),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            '$title · Module prévu dans une prochaine version.',
                          ),
                        ),
                      );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xfff2b705),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: heading),
                              Text(
                                description,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Incidents du jour', style: heading),
                InfoLine('Imprimante POS', BadgeText('OK')),
                InfoLine(
                  'Registre véhicules',
                  BadgeText('Dégradé', warning: true),
                ),
                InfoLine('Vérification permis', BadgeText('OK')),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
