import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/resposta.dart';
import '../services/api_service.dart';
import '../global.dart';
import 'login_page.dart';
import 'log_page.dart';

class RespostaListPage extends StatefulWidget {
  const RespostaListPage({super.key});

  @override
  RespostaListPageState createState() => RespostaListPageState();
}

String? _chatSelecionado;
List<Map<String, String>> _espacos = [];
List<Resposta> _respostas = [];

class RespostaListPageState extends State<RespostaListPage> {
  //late Future<List<Resposta>> _respostas;

  @override
  void initState() {
    super.initState();
    _loadRespostas();
    _carregarEspacos();
    _carregarRespostas();
  }

  Future<void> _carregarRespostas() async {
    String url = 'http://localhost:3001/respostas';
    if (_chatSelecionado != null && _chatSelecionado!.isNotEmpty) {
      url += '?chatId=$_chatSelecionado';
    }

    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      final List jsonList = json.decode(response.body);
      setState(() {
        _respostas = jsonList.map((e) => Resposta.fromJson(e)).toList();
      });
    }
  }

  Future<void> _carregarEspacos() async {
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
  }

  Future<void> _loadRespostas() async {
    final respostas = await ApiService.getRespostas(chatId: _chatSelecionado);
    setState(() {
      _respostas = respostas;
    });
  }

  void _showFormDialog({Resposta? respostaExistente}) async {
    final gatilhoCtrl = TextEditingController(
      text: respostaExistente?.gatilho ?? '',
    );
    final respostaCtrl = TextEditingController(
      text: respostaExistente?.resposta ?? '',
    );
    String tipoSelecionado = respostaExistente?.tipo ?? '';

    final formKey = GlobalKey<FormState>();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) {
        String? chatIdSelecionadoForm = respostaExistente?.chatId;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            respostaExistente == null ? 'Nova Resposta' : 'Editar Resposta',
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: tipoSelecionado.isEmpty ? null : tipoSelecionado,
                    decoration: const InputDecoration(
                      labelText: 'Tipo',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: '', // valor vazio, que deve ser invalidado
                        child: Text(''),
                      ),
                      DropdownMenuItem(
                        value: 'comando',
                        child: Text('Comando'),
                      ),
                      DropdownMenuItem(value: 'botao', child: Text('Botão')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        tipoSelecionado = value ?? '';
                      });
                    },
                    validator:
                        (value) =>
                            value == null || value.isEmpty
                                ? 'Selecione um tipo'
                                : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: gatilhoCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Gatilho',
                      border: OutlineInputBorder(),
                    ),
                    validator:
                        (value) =>
                            value == null || value.isEmpty
                                ? 'Informe o gatilho'
                                : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: respostaCtrl,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      labelText: 'Resposta (use Enter para quebra de linha)',
                      border: OutlineInputBorder(),
                    ),
                    validator:
                        (value) =>
                            value == null || value.isEmpty
                                ? 'Informe a resposta'
                                : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: chatIdSelecionadoForm,
                    decoration: const InputDecoration(labelText: 'Espaço'),
                    items:
                        _espacos
                            .map(
                              (e) => DropdownMenuItem(
                                value: e['chatId'],
                                child: Text(e['chatDesc']!),
                              ),
                            )
                            .toList(),
                    onChanged: (val) {
                      setState(() {
                        chatIdSelecionadoForm = val;
                      });
                    },
                    validator:
                        (value) =>
                            value == null || value.isEmpty
                                ? 'Selecione um espaço'
                                : null,
                  ),
                  /* if (tipoSelecionado == 'comando')
                DropdownButtonFormField<int?>(
                  value: proximoSelecionado,
                  decoration: const InputDecoration(
                    labelText: 'Próximo (opcional)',
                    border: OutlineInputBorder(),
                  ),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Nenhum'),
                    ),
                    ...todasRespostas
                        .where(
                          (r) =>
                              respostaExistente == null ||
                              r.id != respostaExistente.id,
                        )
                        .map(
                          (r) => DropdownMenuItem<int?>(
                            value: r.id,
                            child: Text('${r.id} - ${r.gatilho}'),
                          ),
                        ),
                  ],
                  onChanged:
                      (value) => setState(() => proximoSelecionado = value),
                ), */
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final nova = Resposta(
                  id: respostaExistente?.id,
                  tipo: tipoSelecionado,
                  gatilho: gatilhoCtrl.text.trim(),
                  resposta: respostaCtrl.text.trim(),
                  //proximo: proximoSelecionado,
                  chatId: chatIdSelecionadoForm,
                );
                if (respostaExistente == null) {
                  await ApiService.addResposta(nova);
                } else {
                  await ApiService.editResposta(nova);
                }
                if (!mounted) return;
                Navigator.pop(context);
                _loadRespostas();
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Excluir Resposta'),
            content: const Text(
              'Tem certeza que deseja excluir esta resposta?',
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await ApiService.deleteResposta(id);
                  _loadRespostas();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gerenciar Respostas'),
            Text(Global.usuarioNome, style: const TextStyle(fontSize: 14)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Ver logs',
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LogPage()),
                ),
          ),
        ],
      ),
      body:
          _respostas.isEmpty
              ? const Center(child: Text('Nenhuma resposta cadastrada.'))
              : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Column(
                    children: [
                      if (_espacos.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: DropdownButtonFormField<String>(
                            value: _chatSelecionado,
                            decoration: const InputDecoration(
                              labelText: 'Filtrar por Espaço',
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('Todos os Espaços'),
                              ),
                              ..._espacos.map(
                                (e) => DropdownMenuItem(
                                  value: e['chatId'],
                                  child: Text(e['chatDesc']!),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              setState(() {
                                _chatSelecionado = val;
                              });
                              _loadRespostas(); // ou _carregarRespostas();
                            },
                          ),
                        ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _respostas.length,
                          itemBuilder: (_, i) {
                            final r = _respostas[i];
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 3,
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              child: ListTile(
                                title: Text(
                                  '${r.tipo} → ${r.gatilho}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${r.resposta}\nPróximo: ${r.proximo ?? "Nenhum"}',
                                  style: const TextStyle(height: 1.4),
                                ),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                      ),
                                      onPressed:
                                          () => _showFormDialog(
                                            respostaExistente: r,
                                          ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _confirmDelete(r.id!),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFormDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Nova Resposta'),
        tooltip: 'Nova Resposta',
      ),
    );
  }
}
