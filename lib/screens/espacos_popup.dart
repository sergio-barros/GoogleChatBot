import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class EspacosPopup extends StatefulWidget {
  final List<String> espacosAtuais;
  final Function(List<String>) onSalvar;

  const EspacosPopup({
    super.key,
    required this.espacosAtuais,
    required this.onSalvar,
  });

  @override
  State<EspacosPopup> createState() => _EspacosPopupState();
}

class _EspacosPopupState extends State<EspacosPopup> {
  List<String> espacosSelecionados = [];
  final TextEditingController _buscaController = TextEditingController();
  List<String> sugestoes = [];

  @override
  void initState() {
    super.initState();
    espacosSelecionados = [...widget.espacosAtuais];
  }

  Future<void> buscarEspacos(String termo) async {
    if (termo.length < 3) return;

    final response = await http.get(
      Uri.parse('http://localhost:3001/espacos?pesquisa=$termo'),
    );

    if (response.statusCode == 200) {
      final dados = json.decode(response.body);
      setState(() {
        sugestoes =
            List<String>.from(
              dados.map((e) => e['chatId']),
            ).where((chatId) => !espacosSelecionados.contains(chatId)).toList();
      });
    }
  }

  void adicionarEspaco(String chatId) {
    setState(() {
      espacosSelecionados.add(chatId);
      sugestoes.clear();
      _buscaController.clear();
    });
  }

  void removerEspaco(String chatId) {
    if (espacosSelecionados.length > 1) {
      setState(() {
        espacosSelecionados.remove(chatId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Espaços do Usuário'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 8,
            children:
                espacosSelecionados
                    .map(
                      (chatId) => Chip(
                        label: Text(chatId),
                        deleteIcon: const Icon(Icons.close),
                        onDeleted:
                            espacosSelecionados.length > 1
                                ? () => removerEspaco(chatId)
                                : null,
                      ),
                    )
                    .toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _buscaController,
            decoration: const InputDecoration(
              labelText: 'Buscar espaços',
              suffixIcon: Icon(Icons.search),
            ),
            onChanged: buscarEspacos,
          ),
          const SizedBox(height: 8),
          if (sugestoes.isNotEmpty)
            ...sugestoes.map(
              (chatId) => ListTile(
                title: Text(chatId),
                onTap: () => adicionarEspaco(chatId),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onSalvar(espacosSelecionados);
            Navigator.pop(context);
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
