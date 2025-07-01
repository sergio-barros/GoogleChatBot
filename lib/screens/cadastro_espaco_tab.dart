import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CadastroEspacoTab extends StatefulWidget {
  const CadastroEspacoTab({super.key});

  @override
  State<CadastroEspacoTab> createState() => _CadastroEspacoTabState();
}

class _CadastroEspacoTabState extends State<CadastroEspacoTab> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _chatIdController = TextEditingController();
  final TextEditingController _chatDescController = TextEditingController();
  final TextEditingController _webhookUrlController = TextEditingController();
  final TextEditingController _mensagemPadraoController =
      TextEditingController();

  Future<void> _salvarEspaco() async {
    if (!_formKey.currentState!.validate()) return;

    final Map<String, dynamic> data = {
      'chatId': _chatIdController.text.trim(),
      'chatDesc': _chatDescController.text.trim(),
      'webhookUrl': _webhookUrlController.text.trim(),
      'mensagem_padrao': _mensagemPadraoController.text.trim(),
    };

    final response = await http.post(
      Uri.parse('http://localhost:3001/espacos'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(data),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Espaço cadastrado com sucesso')),
      );
      _formKey.currentState!.reset();
      _chatDescController.clear();
    }
    if (response.statusCode == 400) {
      final json = jsonDecode(response.body);
      if (json['motivo'] == 'duplicado') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Esse Chat ID já foi cadastrado.')),
        );
        return;
      }
    }
  }

  @override
  void dispose() {
    _chatIdController.dispose();
    _chatDescController.dispose();
    _webhookUrlController.dispose();
    _mensagemPadraoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            TextFormField(
              controller: _chatIdController,
              decoration: const InputDecoration(labelText: 'Chat ID'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Informe o chatId';
                }
                if (value.contains(' ')) {
                  return 'O chatId não pode conter espaços';
                }
                if (value.length < 8) {
                  return 'O chatId parece incompleto';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _chatDescController,
              decoration: const InputDecoration(
                labelText: 'Descrição do Espaço',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Informe a Descrição';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _webhookUrlController,
              decoration: const InputDecoration(labelText: 'Webhook URL'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Informe a URL';
                }
                if (value.contains(' ')) {
                  return 'A URL não pode conter espaços';
                }
                if (value.length < 8) {
                  return 'A URL parece pequena';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _mensagemPadraoController,
              decoration: const InputDecoration(labelText: 'Mensagem Padrão'),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Informe a mensagem padrão';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                _salvarEspaco();
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
