import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TrocarSenhaDialog extends StatefulWidget {
  final String email;

  const TrocarSenhaDialog({super.key, required this.email});

  @override
  State<TrocarSenhaDialog> createState() => _TrocarSenhaDialogState();
}

class _TrocarSenhaDialogState extends State<TrocarSenhaDialog> {
  final TextEditingController _senhaController = TextEditingController();
  final TextEditingController _confirmarController = TextEditingController();
  bool _isSaving = false;
  String? _erro;

  Future<void> _salvar() async {
    final senha = _senhaController.text.trim();
    final confirmar = _confirmarController.text.trim();

    if (senha.isEmpty || confirmar.isEmpty) {
      setState(() => _erro = 'Todos os campos são obrigatórios');
      return;
    }

    if (senha != confirmar) {
      setState(() => _erro = 'As senhas não coincidem');
      return;
    }

    setState(() {
      _isSaving = true;
      _erro = null;
    });

    final response = await http.put(
      Uri.parse('http://10.180.100.99:3001/usuarios/redefinir-senha'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'email': widget.email, 'novaSenha': senha}),
    );

    setState(() => _isSaving = false);

    if (response.statusCode == 200) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Senha atualizada com sucesso')),
      );
    } else {
      setState(() => _erro = 'Erro ao atualizar senha');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alterar senha padrão'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Por segurança, altere sua senha.'),
          TextField(
            controller: _senhaController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Nova senha'),
          ),
          TextField(
            controller: _confirmarController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Confirmar nova senha',
            ),
          ),
          if (_erro != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_erro!, style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _salvar,
          child: Text(_isSaving ? 'Salvando...' : 'Salvar'),
        ),
      ],
    );
  }
}
