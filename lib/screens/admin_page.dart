import 'package:flutter/material.dart';
import 'cadastro_espaco_tab.dart';
import 'manutencao_usuarios_tab.dart';
import 'cadastro_usuario_tab.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this); // 3 abas previstas
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administração'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Cadastrar Espaço'),
            Tab(text: 'Manutenção Usuários'),
            Tab(text: 'Cadastrar Usuário'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          CadastroEspacoTab(),
          ManutencaoUsuariosTab(),
          CadastroUsuarioTab(),
        ],
      ),
    );
  }
}
