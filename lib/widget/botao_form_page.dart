import 'package:flutter/material.dart';
import '../models/botao_model.dart';
import '../services/botao_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class BotaoFormPage extends StatefulWidget {
  final BotaoModel? botao;
  const BotaoFormPage({super.key, this.botao});

  @override
  State<BotaoFormPage> createState() => _BotaoFormPageState();
}

class _BotaoFormPageState extends State<BotaoFormPage> {
  List<String> chatIdsSelecionados = [];
  List<Map<String, String>> _espacos = [];
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _mensagemController = TextEditingController();
  List<String> botoes = [];

  @override
  void initState() {
    super.initState();
    _inicializarCampos();
    carregarEspacos();
  }

  void _inicializarCampos() {
    final botao = widget.botao;
    if (botao != null) {
      _nomeController.text = botao.nome;
      _descricaoController.text = botao.descricao ?? '';
      _mensagemController.text = botao.texto;
      botoes = List<String>.from(botao.botoes);
      if (botao.chatIds.isNotEmpty) {
        chatIdsSelecionados = List<String>.from(botao.chatIds);
      }
    }
  }

  Future<void> carregarEspacos() async {
    try {
      final response = await http.get(
        Uri.parse('http://localhost:3001/espacos-do-usuario'),
      );
      if (response.statusCode == 200) {
        final List dados = json.decode(response.body);
        setState(() {
          _espacos =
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
    } catch (e) {
      print('Erro ao carregar espaços: $e');
    }
  }

  void adicionarBotao() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Texto do botão'),
            content: TextField(controller: controller),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    botoes.add(controller.text);
                  });
                  Navigator.pop(context);
                },
                child: const Text('Adicionar'),
              ),
            ],
          ),
    );
  }

  Widget construirCardPreview() {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _mensagemController.text,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children:
                  botoes
                      .map(
                        (b) => ElevatedButton(onPressed: () {}, child: Text(b)),
                      )
                      .toList(),
            ),
          ],
        ),
      ),
    );
  }

  void salvarBotao() async {
    if (_formKey.currentState!.validate() && chatIdsSelecionados.isNotEmpty) {
      for (final chatId in chatIdsSelecionados) {
        final botao = BotaoModel(
          id: widget.botao?.id,
          nome: _nomeController.text,
          descricao: _descricaoController.text,
          chatIds: widget.botao?.chatIds ?? chatIdsSelecionados,
          texto: _mensagemController.text,
          botoes: botoes,
        );
        final service = BotaoService(chatId: chatId);
        try {
          await service.salvar(botao);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Botão salvo com sucesso!'),
                backgroundColor: Colors.green,
              ),
            );
            await Future.delayed(const Duration(milliseconds: 500));
            Navigator.pop(context);
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Erro ao salvar botão: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione pelo menos um espaço')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cadastro de Botão')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nomeController,
              decoration: const InputDecoration(labelText: 'Nome do botão'),
              validator:
                  (value) =>
                      value == null || value.isEmpty ? 'Informe o nome' : null,
            ),
            TextFormField(
              controller: _descricaoController,
              decoration: const InputDecoration(
                labelText: 'Descrição (opcional)',
              ),
            ),
            TextFormField(
              controller: _mensagemController,
              decoration: const InputDecoration(labelText: 'Mensagem'),
              validator:
                  (value) =>
                      value == null || value.isEmpty
                          ? 'Informe a mensagem'
                          : null,
            ),
            const SizedBox(height: 16),
            if (_espacos.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selecionar Espaços',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ..._espacos.map(
                    (e) => CheckboxListTile(
                      value: chatIdsSelecionados.contains(e['chatId']),
                      title: Text(e['chatDesc']!),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            chatIdsSelecionados.add(e['chatId']!);
                          } else {
                            chatIdsSelecionados.remove(e['chatId']);
                          }
                        });
                      },
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children:
                  botoes
                      .map(
                        (b) => Chip(
                          label: Text(b),
                          onDeleted: () => setState(() => botoes.remove(b)),
                        ),
                      )
                      .toList(),
            ),
            TextButton.icon(
              onPressed: adicionarBotao,
              icon: const Icon(Icons.add),
              label: const Text('Adicionar botão'),
            ),
            const SizedBox(height: 24),
            const Text('Prévia', style: TextStyle(fontWeight: FontWeight.bold)),
            construirCardPreview(),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: salvarBotao, child: const Text('Salvar')),
          ],
        ),
      ),
    );
  }
}
