import 'package:flutter/material.dart';
import 'features/home/home_screen.dart';
import 'theme.dart';

void main() => runApp(const CitizenApp());

class CitizenApp extends StatelessWidget {
  const CitizenApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'NZILA Usager',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'PlexSans',
      scaffoldBackgroundColor: canvas,
      colorScheme: ColorScheme.fromSeed(seedColor: navy),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: ink,
          side: const BorderSide(color: edge),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    ),
    home: const HomeScreen(),
  );
}
