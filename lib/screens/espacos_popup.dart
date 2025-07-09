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
  List<Map<String, String>> espacosSelecionados = [];
  final TextEditingController _buscaController = TextEditingController();
  List<Map<String, String>> sugestoes = [];

  @override
  void initState() {
    super.initState();
    _carregarSelecionados();
  }

  Future<void> _carregarSelecionados() async {
    final List<Map<String, String>> carregados = [];
    for (final id in widget.espacosAtuais) {
      try {
        final response = await http.get(
          Uri.parse('http://10.180.100.99:3001/espacos?pesquisa=$id'),
        );
        if (response.statusCode == 200) {
          final List dados = json.decode(response.body);
          final espaco = dados.firstWhere(
            (e) => e['chatId'] == id,
            orElse: () => null,
          );
          if (espaco != null) {
            carregados.add({
              'chatId': espaco['chatId'].toString(),
              'chatDesc': (espaco['chatDesc'] ?? espaco['chatId']).toString(),
            });
            continue;
          }
        }
      } catch (_) {}
      carregados.add({'chatId': id, 'chatDesc': id});
    }
    setState(() => espacosSelecionados = carregados);
  }

  Future<void> buscarEspacos(String termo) async {
    if (termo.length < 3) return;

    final response = await http.get(
      Uri.parse('http://10.180.100.99:3001/espacos?pesquisa=$termo'),
    );

    if (response.statusCode == 200) {
      final dados = json.decode(response.body);
      setState(() {
        sugestoes =
            (dados as List)
                .map<Map<String, String>>(
                  (e) => {
                    'chatId': e['chatId'].toString(),
                    'chatDesc': (e['chatDesc'] ?? e['chatId']).toString(),
                  },
                )
                .where(
                  (e) =>
                      !espacosSelecionados.any(
                        (sel) => sel['chatId'] == e['chatId'],
                      ),
                )
                .toList();
      });
    }
  }

  void adicionarEspaco(Map<String, String> espaco) {
    setState(() {
      espacosSelecionados.add(espaco);
      sugestoes.clear();
      _buscaController.clear();
    });
  }

  void removerEspaco(String chatId) {
    if (espacosSelecionados.length > 1) {
      setState(() {
        espacosSelecionados.removeWhere(
          (element) => element['chatId'] == chatId,
        );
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
                      (espaco) => Chip(
                        label: Text(espaco['chatDesc'] ?? espaco['chatId']!),
                        deleteIcon: const Icon(Icons.close),
                        onDeleted:
                            espacosSelecionados.length > 1
                                ? () => removerEspaco(espaco['chatId']!)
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
              (espaco) => ListTile(
                title: Text(espaco['chatDesc'] ?? espaco['chatId']!),
                subtitle: Text(espaco['chatId']!),
                onTap: () => adicionarEspaco(espaco),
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
            widget.onSalvar(
              espacosSelecionados.map((e) => e['chatId']!).toList(),
            );
            Navigator.pop(context);
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
