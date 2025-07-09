import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../screens/home_page.dart';
import 'trocar_senha_dialog.dart';
import 'package:google_chat_bot/global.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailCtrl = TextEditingController();
  final senhaCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String erro = '';

  void _login() async {
    final email = emailCtrl.text.trim();
    final senha = senhaCtrl.text.trim();

    try {
      final response = await http.post(
        Uri.parse('http://10.180.100.99:3001/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'senha': senha}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (!mounted) return;

        if (data['success'] == true) {
          if (data['senhaPadrao'] == true) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => TrocarSenhaDialog(email: emailCtrl.text),
            );
          } else {
            Global.usuarioEmail = email;
            Global.usuarioNome = data['nome'];
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => HomePage(admin: data['admin'])),
            );
          }
        } else if (data['motivo'] == 'inativo') {
          showDialog(
            context: context,
            builder:
                (_) => AlertDialog(
                  title: const Text('Conta inativa'),
                  content: const Text(
                    'Sua conta está inativa.\nPara mais detalhes, entre em contato com a GEFAN TI através de chamado.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
          );
        } else {
          setState(() => erro = 'E-mail ou senha inválidos');
        }
      } else {
        setState(() => erro = 'Erro de autenticação (${response.statusCode})');
      }
    } catch (e) {
      setState(() => erro = 'Erro na conexão com o servidor');
      // ignore: avoid_print
      print('Erro de login: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final double maxWidth = 400;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.lock, size: 80, color: Colors.teal),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: emailCtrl,
                          decoration: const InputDecoration(
                            labelText: 'E-mail',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.email),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Informe o e-mail';
                            }
                            final emailRegex = RegExp(
                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$',
                            );
                            if (!emailRegex.hasMatch(value))
                              return 'E-mail inválido';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: senhaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Senha',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.lock),
                          ),
                          obscureText: true,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Informe a senha';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () {
                            if (_formKey.currentState!.validate()) {
                              _login();
                            }
                          },
                          child: const Text('Entrar'),
                        ),
                        /* TextButton(
                    onPressed: _abrirCadastro,
                    child: const Text('Cadastrar novo usuário'),
                  ), */
                        if (erro.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              erro,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
