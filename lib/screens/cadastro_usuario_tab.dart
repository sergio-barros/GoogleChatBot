import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CadastroUsuarioTab extends StatefulWidget {
  const CadastroUsuarioTab({super.key});

  @override
  State<CadastroUsuarioTab> createState() => _CadastroUsuarioTabState();
}

class _CadastroUsuarioTabState extends State<CadastroUsuarioTab> {
  final _nomeController = TextEditingController();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _chatIdSearchController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  List<Map<String, String>> _espacosSugeridos = [];
  List<String> _chatIdsAdicionados = [];

  bool _chatIdValido = true;

  Future<void> _buscarEspacos(String termo) async {
    if (termo.length < 3) {
      setState(() => _espacosSugeridos = []);
      return;
    }

    final response = await http.get(
      Uri.parse('http://10.180.100.99:3001/espacos?pesquisa=$termo'),
    );

    if (response.statusCode == 200) {
      final List dados = json.decode(response.body);
      setState(() {
        _espacosSugeridos =
            dados
                .map<Map<String, String>>(
                  (e) => {
                    'chatId': e['chatId'].toString(),
                    'chatDesc': (e['chatDesc'] ?? e['chatId']).toString(),
                  },
                )
                .toList();
      });
    }
  }

  void _adicionarChatId(String chatId) {
    if (!_chatIdsAdicionados.contains(chatId)) {
      setState(() {
        _chatIdsAdicionados.add(chatId);
        _chatIdSearchController.clear();
        _espacosSugeridos = [];
        _chatIdValido = true;
      });
    }
  }

  void _removerChatId(String chatId) {
    setState(() => _chatIdsAdicionados.remove(chatId));
  }

  Future<void> _cadastrarUsuario() async {
    final url = Uri.parse('http://10.180.100.99:3001/usuarios');
    final body = jsonEncode({
      "nome": _nomeController.text.trim(),
      "email": _emailController.text.trim(),
      "senha": _senhaController.text.trim(),
      "chatIds": _chatIdsAdicionados,
      "admin": false,
      "status": true,
    });

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usuário cadastrado com sucesso!')),
      );
      _formKey.currentState!.reset();
      setState(() {
        _chatIdsAdicionados.clear();
        _chatIdValido = true;
      });
      _nomeController.clear();
      _emailController.clear();
      _senhaController.clear();
      _chatIdSearchController.clear();
      setState(() => _espacosSugeridos = []);
    } else {
      String mensagemErro = 'Erro ao cadastrar usuário.';
      try {
        final Map<String, dynamic> jsonBody = jsonDecode(response.body);
        if (jsonBody.containsKey('erro')) {
          mensagemErro = jsonBody['erro'];
        }
      } catch (_) {
        // Se der erro no parse do JSON, mantém mensagem padrão
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagemErro)));
    }
  }

  bool _isEmailValid(String email) {
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return emailRegex.hasMatch(email);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _nomeController,
              decoration: const InputDecoration(labelText: 'Nome'),
              validator:
                  (value) =>
                      value == null || value.isEmpty ? 'Informe o nome' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Informe o email';
                } else if (!_isEmailValid(value)) {
                  return 'Email inválido';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _senhaController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Senha'),
              validator:
                  (value) =>
                      value == null || value.isEmpty ? 'Informe a senha' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _chatIdSearchController,
              decoration: InputDecoration(
                labelText: 'Adicionar Chat ID',
                errorText:
                    _chatIdValido ? null : 'Adicione pelo menos um Chat ID.',
              ),
              onChanged: _buscarEspacos,
            ),
            ..._espacosSugeridos.map(
              (e) => ListTile(
                title: Text(e['chatDesc']!),
                trailing: IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _adicionarChatId(e['chatId']!),
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children:
                  _chatIdsAdicionados.map((chatId) {
                    return Chip(
                      label: Text(chatId),
                      onDeleted: () => _removerChatId(chatId),
                    );
                  }).toList(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                final isValid = _formKey.currentState!.validate();
                final chatValido = _chatIdsAdicionados.isNotEmpty;

                setState(() {
                  _chatIdValido = chatValido;
                });

                if (isValid && chatValido) {
                  _cadastrarUsuario();
                }
              },
              child: const Text('Cadastrar'),
            ),
          ],
        ),
      ),
    );
  }
}
