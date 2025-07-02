import 'package:flutter/material.dart';

import '../models/botao_model.dart';
import '../services/botao_service.dart';
import '../services/espaco_service.dart';
import '../widget/botao_form_page.dart';

class BotaoListPage extends StatefulWidget {
  const BotaoListPage({super.key});

  @override
  State<BotaoListPage> createState() => _BotaoListPageState();
}

class _BotaoListPageState extends State<BotaoListPage> {
  List<BotaoModel> _botoes = [];
  List<Map<String, String>> _espacos = [];
  String? chatIdSelecionado;

  String _obterNomeEspaco(String? chatId) {
    final espaco = _espacos.firstWhere(
      (e) => e['chatId'] == chatId,
      orElse: () => <String, String>{},
    );
    return espaco['nome'] ?? chatId ?? '';
  }

  @override
  void initState() {
    super.initState();
    carregarEspacos();
  }

  Future<void> carregarEspacos() async {
    try {
      final espacos = await EspacoService().listarEspacosDoUsuario();
      setState(() {
        _espacos = espacos;
        if (_espacos.isNotEmpty) {
          //chatIdSelecionado = _espacos.first['chatId'];
          carregarBotoes();
        }
      });
    } catch (e) {
      print('Erro ao carregar espaços: $e');
    }
  }

  Future<void> carregarBotoes() async {
    try {
      final botoes = await BotaoService(chatId: chatIdSelecionado).listar();
      setState(() => _botoes = botoes);
    } catch (e) {
      print('Erro ao carregar botões: $e');
    }
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Excluir Botão'),
            content: const Text('Tem certeza que deseja excluir este botão?'),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    await BotaoService().excluir(id);
                    carregarBotoes();
                  } catch (e) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                },
                child: const Text('Sim'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
            ],
          ),
    );
  }

  Future<void> navegarParaFormulario({
    BotaoModel? botao,
    bool duplicar = false,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => BotaoFormPage(
              botao:
                  duplicar && botao != null
                      ? BotaoModel(
                        //id: null,
                        nome: '${botao.nome} (cópia)',
                        chatId: botao.chatId,
                        botoes: botao.botoes,
                        resposta: botao.resposta,
                      )
                      : botao,
            ),
      ),
    );
    carregarBotoes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gerenciar Botões')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: DropdownButtonFormField<String>(
                  value: chatIdSelecionado,
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por Espaço',
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todos')),
                    ..._espacos.map((espaco) {
                      return DropdownMenuItem(
                        value: espaco['chatId'],
                        child: Text(espaco['nome'] ?? ''),
                      );
                    }).toList(),
                  ],
                  onChanged: (valor) {
                    setState(() {
                      chatIdSelecionado = valor;
                    });
                    carregarBotoes();
                  },
                ),
              ),
              Expanded(
                child:
                    _botoes.isEmpty
                        ? const Center(child: Text('Nenhum botão cadastrado.'))
                        : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _botoes.length,
                          itemBuilder: (_, index) {
                            final botao = _botoes[index];
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 3,
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              child: ListTile(
                                title: Text(
                                  botao.nome,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Ação: ${botao.acao ?? ''}'),
                                    Text(
                                      'Espaço: ${_obterNomeEspaco(botao.chatId)}',
                                    ),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.copy),
                                      onPressed:
                                          () => navegarParaFormulario(
                                            botao: botao,
                                            duplicar: true,
                                          ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed:
                                          () => navegarParaFormulario(
                                            botao: botao,
                                          ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed:
                                          () => _confirmDelete(botao.id!),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => navegarParaFormulario(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
