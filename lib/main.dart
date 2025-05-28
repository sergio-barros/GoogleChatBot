import 'package:flutter/material.dart';
import 'package:google_chat_bot/screens/botao_list_page.dart';
import 'package:google_chat_bot/widget/botao_form_page.dart';
import 'screens/login_page.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bot Suporte FarmaSESI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: LoginPage(),
      routes: {
        '/botoes': (_) => const BotaoListPage(),
        '/botoes/form': (_) => const BotaoFormPage(),
      },
    );
  }
}
