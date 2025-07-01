import 'package:flutter/material.dart';
import 'package:google_chat_bot/global.dart';
import 'package:google_chat_bot/screens/login_page.dart';
import 'resposta_list_page.dart';
import 'alerta_page.dart';
import 'admin_page.dart';

class HomePage extends StatelessWidget {
  final int admin;

  const HomePage({super.key, required this.admin});

  @override
  Widget build(BuildContext context) {
    const double maxWidth = 500;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Principal'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () {
              Global.usuarioEmail = '';
              Global.usuarioNome = '';
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF1F8E9), Color(0xFFE8F5E9)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      leading: const Icon(
                        Icons.smart_button,
                        size: 32,
                        color: Colors.indigo,
                      ),
                      title: const Text(
                        'Gerenciar Botões',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        Navigator.pushNamed(context, '/botoes');
                      },
                    ),
                  ),
                  const SizedBox(height: 0),
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      leading: const Icon(
                        Icons.chat,
                        size: 32,
                        color: Colors.blue,
                      ),
                      title: const Text(
                        'Gerenciar Respostas do Bot',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RespostaListPage(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 0),
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      leading: const Icon(
                        Icons.notifications_active,
                        size: 32,
                        color: Colors.orange,
                      ),
                      title: const Text(
                        'Gerenciar Alertas Programados',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AlertaPage()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 0),
                  if (admin == 1)
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        leading: const Icon(
                          Icons.admin_panel_settings,
                          size: 32,
                          color: Colors.green,
                        ),
                        title: const Text(
                          'Administração',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AdminPage(),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
