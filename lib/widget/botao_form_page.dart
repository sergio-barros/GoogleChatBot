import 'package:flutter/material.dart';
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
  String? _acaoError;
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
    final invalid = RegExp(r'[^A-Za-z0-9_-]');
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
      _formKey.currentState!.reset();
      setState(() {
        _botoes.clear();
        chatIdSelecionado = null;
      });
      _nomeController.clear();
      _tituloController.clear();
      _mensagemController.clear();
      _acaoController.clear();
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
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  contentPadding: EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 12,
                  ),
                ),
                validator:
                    (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tituloController,
                decoration: const InputDecoration(
                  labelText: 'Título da Mensagem',
                  contentPadding: EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 12,
                  ),
                ),
                validator:
                    (value) => value!.isEmpty ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _mensagemController,
                decoration: const InputDecoration(
                  labelText: 'Corpo da Mensagem',
                  contentPadding: EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 12,
                  ),
                ),
                maxLines: null,
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _acaoController,
                decoration: InputDecoration(
                  labelText: 'Ação (gatilho da resposta)',
                  errorText: _acaoError,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 12,
                  ),
                ),
                enabled: chatIdSelecionado != null,
                onChanged: (value) {
                  final sanitized = value.replaceAll(
                    RegExp(r'[^A-Za-z0-9_-]'),
                    '',
                  );
                  if (sanitized != value) {
                    _acaoController.text = sanitized;
                    _acaoController.selection = TextSelection.fromPosition(
                      TextPosition(offset: sanitized.length),
                    );
                    setState(
                      () =>
                          _acaoError =
                              'A ação não pode conter espaços ou acentos.',
                    );
                  } else if (_acaoError != null) {
                    setState(() => _acaoError = null);
                  }
                },
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? 'Informe a ação'
                            : null,
              ),
              const SizedBox(height: 12),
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
                              String? acaoError;
                              String? textoError;
                              return StatefulBuilder(
                                builder:
                                    (context, setStateDialog) => AlertDialog(
                                      title: const Text('Editar Botão'),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextField(
                                            controller: textoController,
                                            decoration: InputDecoration(
                                              labelText: 'Texto',
                                              errorText: textoError,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          TextField(
                                            controller: acaoController,
                                            decoration: InputDecoration(
                                              labelText: 'Ação',
                                              errorText: acaoError,
                                            ),
                                            onChanged: (value) {
                                              final sanitized = value
                                                  .replaceAll(
                                                    RegExp(r'[^A-Za-z0-9_-]'),
                                                    '',
                                                  );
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
                                                      acaoError =
                                                          'A ação não pode conter espaços ou acentos.',
                                                );
                                              } else if (acaoError != null) {
                                                setStateDialog(
                                                  () => acaoError = null,
                                                );
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            if (textoController.text.isEmpty ||
                                                acaoController.text.isEmpty ||
                                                acaoError != null) {
                                              setStateDialog(() {
                                                if (textoController
                                                    .text
                                                    .isEmpty) {
                                                  textoError =
                                                      'Informe o texto';
                                                }
                                                if (acaoController
                                                    .text
                                                    .isEmpty) {
                                                  acaoError = 'Informe a ação';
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
                      String? acaoError;
                      String? textoError;
                      return StatefulBuilder(
                        builder:
                            (context, setStateDialog) => AlertDialog(
                              title: const Text('Novo Botão'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    controller: textoController,
                                    decoration: InputDecoration(
                                      labelText: 'Texto',
                                      errorText: textoError,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: acaoController,
                                    decoration: InputDecoration(
                                      labelText: 'Ação',
                                      errorText: acaoError,
                                    ),
                                    onChanged: (value) {
                                      final sanitized = value.replaceAll(
                                        RegExp(r'[^A-Za-z0-9_-]'),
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
                                              acaoError =
                                                  'A ação não pode conter espaços ou acentos.',
                                        );
                                      } else if (acaoError != null) {
                                        setStateDialog(() => acaoError = null);
                                      }
                                    },
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    if (textoController.text.isEmpty ||
                                        acaoController.text.isEmpty ||
                                        acaoError != null) {
                                      setStateDialog(() {
                                        if (textoController.text.isEmpty) {
                                          textoError = 'Informe o texto';
                                        }
                                        if (acaoController.text.isEmpty) {
                                          acaoError = 'Informe a ação';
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
              const SizedBox(height: 15),
              ElevatedButton(onPressed: _salvar, child: Text('Salvar')),
            ],
          ),
        ),
      ),
    );
  }
}
