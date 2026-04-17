import 'package:flutter/material.dart';
import 'pages/login_page.dart';

void main() {
  runApp(const PosBatuApp());
}

class PosBatuApp extends StatelessWidget {
  const PosBatuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RockPOS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6D00),
          primary: const Color(0xFF263238),
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const LoginPage(), 
    );
  }
}