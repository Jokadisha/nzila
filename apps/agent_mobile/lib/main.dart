import 'package:flutter/material.dart';
import 'package:nzila/theme/agent_theme.dart';
import 'package:nzila/features/auth/login_screen.dart';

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
