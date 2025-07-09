import 'dart:convert';
import '../services/espaco_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../models/resposta.dart';
import '../models/botao_model.dart';
import '../services/api_service.dart';
import '../services/botao_service.dart';
import '../global.dart';
import 'log_page.dart';

class RespostaListPage extends StatefulWidget {
  const RespostaListPage({super.key});

  @override
  RespostaListPageState createState() => RespostaListPageState();
}

String? _chatSelecionado;
List<Map<String, String>> _espacos = [];
List<Resposta> _respostas = [];
List<BotaoModel> _botoesDisponiveis = [];
// ignore: unused_element
List<String> _acoesDisponiveis = [];

class RespostaListPageState extends State<RespostaListPage> {
  String tipoSelecionado = '';

  @override
  void initState() {
    super.initState();
    _loadRespostas();
    _carregarEspacos();
    _carregarBotoes();
    _carregarRespostas();
    _carregarAcoes();
  }

  Future<void> _carregarAcoes() async {
    final acoes = await BotaoService().listarAcoes();
    setState(() => _acoesDisponiveis = acoes);
    try {
      final response = await http.get(
        Uri.parse('http://10.180.100.99:3001/botoes'),
        headers: {'X-User-Email': Global.usuarioEmail},
      );
      if (response.statusCode == 200) {
        final List dados = jsonDecode(response.body);
        setState(() {
          _acoesDisponiveis =
              dados
                  .map((b) => b['acao']?.toString() ?? '')
                  .where((a) => a.isNotEmpty)
                  .toSet()
                  .toList();
        });
      }
    } catch (e) {
      print('Erro ao carregar ações: $e');
    }
  }

  Future<void> _carregarBotoes() async {
    try {
      final botoes = await BotaoService().listar();
      setState(() => _botoesDisponiveis = botoes);
    } catch (e) {
      print('Erro ao carregar botões: $e');
    }
  }

  Future<void> _carregarRespostas() async {
    String url = 'http://10.180.100.99:3001/respostas';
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
    final dados = await EspacoService().listarEspacosDoUsuario();
    setState(() {
      _espacos = dados;
    });
    print('Espaços carregados: $_espacos');
  }

  Future<void> _loadRespostas() async {
    final respostas = await ApiService.getRespostas(chatId: _chatSelecionado);
    setState(() {
      _respostas = respostas;
    });
  }

  String _obterNomeEspaco(String? chatId) {
    final espaco = _espacos.firstWhere(
      (e) => e['chatId'] == chatId,
      orElse: () => <String, String>{},
    );
    return espaco['nome'] ?? chatId ?? '';
  }

  void _showFormDialog({Resposta? respostaExistente}) async {
    final gatilhoCtrl = TextEditingController(
      text: respostaExistente?.gatilho ?? '',
    );
    final respostaCtrl = TextEditingController(
      text:
          respostaExistente?.tipo == 'botao'
              ? ''
              : respostaExistente?.resposta ?? '',
    );
    tipoSelecionado = respostaExistente?.tipo ?? '';
    BotaoModel? botaoSelecionado;

    if (respostaExistente != null && respostaExistente.tipo == 'botao') {
      try {
        botaoSelecionado = _botoesDisponiveis.firstWhere(
          (b) => b.acao == respostaExistente.gatilho,
        );
      } catch (_) {
        botaoSelecionado = null;
      }
    }

    final formKey = GlobalKey<FormState>();
    String? chatIdSelecionadoForm = respostaExistente?.chatId;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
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
                          DropdownMenuItem(value: '', child: Text('')),
                          DropdownMenuItem(
                            value: 'comando',
                            child: Text('Comando'),
                          ),
                          DropdownMenuItem(
                            value: 'botao',
                            child: Text('Botão'),
                          ),
                        ],
                        onChanged: (value) {
                          setStateDialog(() {
                            tipoSelecionado = value ?? '';
                            respostaCtrl.clear();
                            botaoSelecionado = null;
                          });
                        },
                        validator:
                            (value) =>
                                value == null || value.isEmpty
                                    ? 'Selecione um tipo'
                                    : null,
                      ),
                      const SizedBox(height: 12),
                      if (tipoSelecionado == 'botao')
                        DropdownButtonFormField<BotaoModel>(
                          value: botaoSelecionado,
                          items:
                              _botoesDisponiveis.map((b) {
                                return DropdownMenuItem(
                                  value: b,
                                  child: Text(b.nome),
                                );
                              }).toList(),
                          onChanged: (b) {
                            setStateDialog(() {
                              botaoSelecionado = b;
                              gatilhoCtrl.text = b?.acao ?? '';
                            });
                          },
                          decoration: const InputDecoration(
                            labelText: 'Botão reutilizável',
                          ),
                        ),
                      if (tipoSelecionado == 'botao') ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: gatilhoCtrl,
                          readOnly: true,
                          decoration: const InputDecoration(
                            labelText: 'Gatilho (ação do botão)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: gatilhoCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Gatilho',
                            border: OutlineInputBorder(),
                          ),
                          validator:
                              (v) =>
                                  v == null || v.isEmpty
                                      ? 'Informe o gatilho'
                                      : null,
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (tipoSelecionado != 'botao')
                        TextFormField(
                          controller: respostaCtrl,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          decoration: const InputDecoration(
                            labelText:
                                'Resposta (use Enter para quebra de linha)',
                            border: OutlineInputBorder(),
                          ),
                          validator:
                              (value) =>
                                  value == null || value.isEmpty
                                      ? 'Informe a resposta'
                                      : null,
                        ),
                      const SizedBox(height: 12),
                      if (tipoSelecionado == 'botao' &&
                          botaoSelecionado != null &&
                          botaoSelecionado!.resposta.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Prévia da Resposta',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              buildPreview(botaoSelecionado!.resposta),
                            ],
                          ),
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
                          setStateDialog(() {
                            chatIdSelecionadoForm = val;
                          });
                        },
                        validator:
                            (value) =>
                                value == null || value.isEmpty
                                    ? 'Selecione um espaço'
                                    : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final payload =
                        tipoSelecionado == 'botao'
                            ? botaoSelecionado?.resposta
                            : respostaCtrl.text.trim();

                    final nova = Resposta(
                      id: respostaExistente?.id,
                      tipo: tipoSelecionado,
                      gatilho: gatilhoCtrl.text.trim(),
                      resposta: payload,
                      chatId: chatIdSelecionadoForm,
                    );

                    try {
                      if (respostaExistente == null) {
                        await ApiService.addResposta(nova);
                      } else {
                        await ApiService.editResposta(nova);
                      }

                      if (!mounted) return;
                      Navigator.pop(context);
                      _loadRespostas();
                    } catch (e) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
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
                  try {
                    await ApiService.deleteResposta(id);
                    _loadRespostas();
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

  Widget buildPreview(dynamic estrutura) {
    if (estrutura.isEmpty) return Container();

    final card = estrutura['cards'][0];
    final titulo = card['header']['title'];
    final widgets = List<Map<String, dynamic>>.from(
      card['sections'][0]['widgets'] ?? [],
    );

    final texto =
        widgets.firstWhere(
          (w) => w.containsKey('textParagraph'),
          orElse:
              () => {
                'textParagraph': {'text': ''},
              },
        )['textParagraph']['text'];

    final botoes =
        widgets.firstWhere(
          (w) => w.containsKey('buttons'),
          orElse: () => {'buttons': []},
        )['buttons'];

    return Card(
      margin: const EdgeInsets.only(top: 20),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (texto.isNotEmpty) Text(texto),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children:
                  botoes.map<Widget>((b) {
                    final text = b['textButton']['text'];
                    return ElevatedButton(onPressed: () {}, child: Text(text));
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [const Text('Gerenciar Respostas')],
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
                  value:
                      _espacos.any((e) => e['chatId'] == _chatSelecionado)
                          ? _chatSelecionado
                          : null,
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
                    _loadRespostas();
                  },
                ),
              ),
              Expanded(
                child:
                    _respostas.isEmpty
                        ? const Center(
                          child: Text('Nenhuma resposta cadastrada.'),
                        )
                        : ListView.builder(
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
                                  'Tipo: ${r.tipo}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Ação: ${r.gatilho}'),
                                    Text(
                                      'Espaço: ${_obterNomeEspaco(r.chatId)}',
                                    ),
                                  ],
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
