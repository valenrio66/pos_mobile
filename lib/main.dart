import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'pages/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await dotenv.load(fileName: ".env");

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
        fontFamily: 'Roboto', // Pastikan Anda sudah mendaftarkan font ini jika ingin dipakai
      ),
      home: const LoginPage(), 
    );
  }
}