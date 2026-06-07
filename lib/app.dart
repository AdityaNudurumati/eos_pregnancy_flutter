import 'package:flutter/material.dart';

import 'features/pregnancy/pregnancy_checkin_screen.dart';

class EosPregnancyApp extends StatelessWidget {
  const EosPregnancyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EOS Pregnancy Check-In',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.light,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const PregnancyCheckInScreen(),
    );
  }
}
