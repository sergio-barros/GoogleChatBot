import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_chat_bot/models/botao_model.dart';
import 'package:google_chat_bot/services/botao_service.dart';
import 'package:google_chat_bot/services/espaco_service.dart';

class BotaoFormPage extends StatefulWidget {
  final BotaoModel? botao;

  const BotaoFormPage({Key? key, this.botao}) : super(key: key);

  @override
  _BotaoFormPageState createState() => _BotaoFormPageState();
}

class _BotaoFormPageState extends State<BotaoFormPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _mensagemController = TextEditingController();
  final TextEditingController _acaoController = TextEditingController();
  final List<Map<String, String>> _botoes = [];
  // ignore: unused_field
  int? _botaoId;
  String? chatIdSelecionado;
  List<Map<String, String>> _espacos = [];

  @override
  void initState() {
    super.initState();

    _botaoId = widget.botao?.id;
    final botao = widget.botao;
    if (botao != null) {
      _nomeController.text = botao.nome;
      if (botao.chatId != null) {
        chatIdSelecionado = botao.chatId;
      }
      _acaoController.text = botao.acao ?? '';

      final card = botao.resposta['cards']?[0];
      _tituloController.text = card?['header']?['title'] ?? '';
      final widgetsRaw = card?['sections']?[0]?['widgets'];
      final widgets =
          (widgetsRaw is List)
              ? widgetsRaw.whereType<Map<String, dynamic>>().toList()
              : <Map<String, dynamic>>[];

      final textParagraph = widgets.firstWhere(
        (w) => w.containsKey('textParagraph'),
        orElse:
            () => {
              'textParagraph': {'text': ''},
            },
      );
      _mensagemController.text = textParagraph['textParagraph']['text'] ?? '';

      final botoesList =
          widgets.firstWhere(
            (w) => w.containsKey('buttons'),
            orElse: () => {'buttons': []},
          )['buttons'];

      _botoes.clear();
      for (var botaoItem in botoesList) {
        _botoes.add({
          'texto': botaoItem['textButton']['text'],
          'acao':
              botaoItem['textButton']['onClick']['action']['actionMethodName'],
        });
      }
    }
    carregarEspacos();
  }

  Future<void> carregarEspacos() async {
    try {
      final espacos = await EspacoService().listarEspacosDoUsuario();
      setState(() {
        _espacos =
            espacos
                .map(
                  (e) => {
                    'chatId': e['chatId']!,
                    'chatDesc': e['nome'] ?? e['chatId']!,
                  },
                )
                .toList();
      });
    } catch (e) {
      print('Erro ao carregar espaços: $e');
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _tituloController.dispose();
    _mensagemController.dispose();
    _acaoController.dispose();
    super.dispose();
  }

  Map<String, dynamic> montarEstruturaGoogleChat(
    String titulo,
    String mensagem,
    List<Map<String, String>> botoes,
  ) {
    return {
      "cards": [
        {
          "header": {"title": titulo},
          "sections": [
            {
              "widgets": [
                {
                  "textParagraph": {"text": mensagem},
                },
                {
                  "buttons":
                      botoes.map((botao) {
                        return {
                          "textButton": {
                            "text": botao['texto'],
                            "onClick": {
                              "action": {"actionMethodName": botao['acao']},
                            },
                          },
                        };
                      }).toList(),
                },
              ],
            },
          ],
        },
      ],
    };
  }

  Future<String?> _validarAcao(String acao) async {
    final invalid = RegExp(r'[\sáéíóúàèìòùãõâêôçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÔÇ]');
    if (invalid.hasMatch(acao)) {
      return 'A ação não pode conter espaços ou acentos.';
    }

    // A validação de duplicidade só deve ocorrer ao cadastrar (POST)
    if (widget.botao?.id != null) return null;
    if (chatIdSelecionado == null) return null;

    try {
      final botoes = await BotaoService(chatId: chatIdSelecionado).listar();
      final duplicado =
          botoes.where((b) => b.acao != null && b.acao == acao).toList();
      if (duplicado.isNotEmpty) {
        final b = duplicado.first;
        // Busca o chatDesc referente ao chatId do botão
        final espaco = _espacos.firstWhere(
          (e) => e['chatId'] == b.chatId,
          orElse: () => {'chatDesc': b.chatId ?? ''},
        );
        final desc = espaco['chatDesc'] ?? b.chatId ?? '';
        return 'A ação já está vinculada ao botão ${b.nome} no espaço $desc.';
      }
    } catch (_) {}

    return null;
  }

  void _salvar() async {
    if (!(_formKey.currentState!.validate() && chatIdSelecionado != null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha os campos obrigatórios!')),
      );
      return;
    }

    final erro = await _validarAcao(_acaoController.text);
    if (erro != null) {
      await showDialog(
        context: context,
        builder:
            (_) => AlertDialog(
              content: Text(erro),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
      );
      return;
    }

    final estrutura = montarEstruturaGoogleChat(
      _tituloController.text,
      _mensagemController.text,
      _botoes,
    );

    final botao = BotaoModel(
      id: widget.botao?.id,
      nome: _nomeController.text,
      chatId: chatIdSelecionado,
      botoes: _botoes,
      resposta: estrutura,
      acao: _acaoController.text.toString(),
    );

    try {
      print("Form: _salvar >> try  $chatIdSelecionado");
      await BotaoService().salvar(botao);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Botão salvo com sucesso!')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao salvar ou atualizar botão (form)'),
        ),
      );
    }
  }

  Widget buildPreview(Map<String, dynamic> estrutura) {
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
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
    final estruturaAtual = montarEstruturaGoogleChat(
      _tituloController.text,
      _mensagemController.text,
      _botoes,
    );

    return Scaffold(
      appBar: AppBar(title: Text('Cadastro de Botão')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nomeController,
                decoration: InputDecoration(labelText: 'Nome'),
                validator:
                    (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              TextFormField(
                controller: _tituloController,
                decoration: InputDecoration(labelText: 'Título da Mensagem'),
                validator:
                    (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              TextFormField(
                controller: _mensagemController,
                decoration: InputDecoration(labelText: 'Corpo da Mensagem'),
                maxLines: null,
              ),
              const SizedBox(height: 16),
              if (_espacos.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selecionar Espaço',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    DropdownButtonFormField<String>(
                      value: chatIdSelecionado,
                      decoration: const InputDecoration(
                        hintText: 'Escolha um espaço',
                      ),
                      items:
                          _espacos
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e['chatId']!,
                                  child: Text(e['chatDesc']!),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        setState(() {
                          chatIdSelecionado = value;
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
              TextFormField(
                controller: _acaoController,
                decoration: const InputDecoration(
                  labelText: 'Ação (gatilho da resposta)',
                ),
                enabled: chatIdSelecionado != null,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')),
                ],
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? 'Informe a ação'
                            : null,
              ),
              const SizedBox(height: 20),
              Text('Botões'),
              ..._botoes.asMap().entries.map((entry) {
                final index = entry.key;
                final b = entry.value;
                return ListTile(
                  title: Text(b['texto']!),
                  subtitle: Text(b['acao']!),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit, color: Colors.blue),
                        onPressed: () async {
                          final textoController = TextEditingController(
                            text: b['texto'],
                          );
                          final acaoController = TextEditingController(
                            text: b['acao'],
                          );

                          await showDialog(
                            context: context,
                            builder: (_) {
                              String? error;
                              return StatefulBuilder(
                                builder:
                                    (context, setStateDialog) => AlertDialog(
                                      title: const Text('Editar Botão'),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextField(
                                            controller: textoController,
                                            decoration: const InputDecoration(
                                              labelText: 'Texto',
                                            ),
                                          ),
                                          TextField(
                                            controller: acaoController,
                                            decoration: InputDecoration(
                                              labelText: 'Ação',
                                              errorText: error,
                                            ),
                                            onChanged: (value) {
                                              final invalid = RegExp(
                                                r'[\sáéíóúàèìòùãõâêôçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÔÇ]',
                                              );
                                              final sanitized = value
                                                  .replaceAll(invalid, '');
                                              if (sanitized != value) {
                                                acaoController.text = sanitized;
                                                acaoController.selection =
                                                    TextSelection.fromPosition(
                                                      TextPosition(
                                                        offset:
                                                            sanitized.length,
                                                      ),
                                                    );
                                                setStateDialog(
                                                  () =>
                                                      error =
                                                          'A ação não pode conter espaços ou acentos.',
                                                );
                                              } else {
                                                setStateDialog(
                                                  () =>
                                                      error =
                                                          sanitized.isEmpty
                                                              ? 'Informe a ação'
                                                              : null,
                                                );
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            if (acaoController.text.isEmpty ||
                                                error != null) {
                                              setStateDialog(() {
                                                if (acaoController
                                                    .text
                                                    .isEmpty) {
                                                  error = 'Informe a ação';
                                                }
                                              });
                                              return;
                                            }

                                            setState(() {
                                              _botoes[index] = {
                                                'texto': textoController.text,
                                                'acao': acaoController.text,
                                              };
                                            });
                                            Navigator.pop(context);
                                          },
                                          child: const Text('Salvar'),
                                        ),
                                      ],
                                    ),
                              );
                            },
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          setState(() {
                            _botoes.removeAt(index);
                          });
                        },
                      ),
                    ],
                  ),
                );
              }).toList(),
              ElevatedButton(
                onPressed: () async {
                  final textoController = TextEditingController();
                  final acaoController = TextEditingController();

                  await showDialog(
                    context: context,
                    builder: (_) {
                      String? error;
                      return StatefulBuilder(
                        builder:
                            (context, setStateDialog) => AlertDialog(
                              title: const Text('Novo Botão'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    controller: textoController,
                                    decoration: const InputDecoration(
                                      labelText: 'Texto',
                                    ),
                                  ),
                                  TextField(
                                    controller: acaoController,
                                    decoration: InputDecoration(
                                      labelText: 'Ação',
                                      errorText: error,
                                    ),
                                    onChanged: (value) {
                                      final invalid = RegExp(
                                        r'[\sáéíóúàèìòùãõâêôçÁÉÍÓÚÀÈÌÒÙÃÕÂÊÔÇ]',
                                      );
                                      final sanitized = value.replaceAll(
                                        invalid,
                                        '',
                                      );
                                      if (sanitized != value) {
                                        acaoController.text = sanitized;
                                        acaoController.selection =
                                            TextSelection.fromPosition(
                                              TextPosition(
                                                offset: sanitized.length,
                                              ),
                                            );
                                        setStateDialog(
                                          () =>
                                              error =
                                                  'A ação não pode conter espaços ou acentos.',
                                        );
                                      } else {
                                        setStateDialog(
                                          () =>
                                              error =
                                                  sanitized.isEmpty
                                                      ? 'Informe a ação'
                                                      : null,
                                        );
                                      }
                                    },
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    if (acaoController.text.isEmpty ||
                                        error != null) {
                                      setStateDialog(() {
                                        if (acaoController.text.isEmpty) {
                                          error = 'Informe a ação';
                                        }
                                      });
                                      return;
                                    }

                                    setState(() {
                                      _botoes.add({
                                        'texto': textoController.text,
                                        'acao': acaoController.text,
                                      });
                                    });
                                    Navigator.pop(context);
                                  },
                                  child: const Text('Adicionar'),
                                ),
                              ],
                            ),
                      );
                    },
                  );
                },
                child: const Text('Adicionar Botão'),
              ),
              buildPreview(estruturaAtual),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _salvar, child: Text('Salvar')),
            ],
          ),
        ),
      ),
    );
  }
}
