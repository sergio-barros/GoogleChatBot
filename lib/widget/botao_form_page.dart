import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_chat_bot/models/botao_model.dart';

class BotaoFormPage extends StatefulWidget {
  final BotaoModel? botao;

  const BotaoFormPage({Key? key, this.botao}) : super(key: key);

  @override
  _BotaoFormPageState createState() => _BotaoFormPageState();
}

class _BotaoFormPageState extends State<BotaoFormPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nomeController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _mensagemController = TextEditingController();
  final TextEditingController _textoController = TextEditingController();
  final TextEditingController _acaoController = TextEditingController();
  final List<Map<String, String>> _botoes = [];
  List<String> chatIdsSelecionados = [];
  List<Map<String, String>> _espacos = [];

  @override
  void initState() {
    super.initState();
    final botao = widget.botao;
    if (botao != null) {
      _nomeController.text = botao.nome;
      _descricaoController.text = botao.descricao ?? '';
      _textoController.text = botao.texto;
      chatIdsSelecionados = List<String>.from(botao.chatIds);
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

  void _salvar() async {
    if (_formKey.currentState!.validate() && chatIdsSelecionados.isNotEmpty) {
      final estrutura = montarEstruturaGoogleChat(
        _tituloController.text,
        _mensagemController.text,
        _botoes,
      );

      for (final chatId in chatIdsSelecionados) {
        final botao = BotaoModel(
          nome: _nomeController.text,
          descricao: _descricaoController.text,
          chatIds: [chatId],
          texto: _textoController.text,
          botoes: _botoes,
          resposta: estrutura,
          acao: _acaoController.text.toString(),
        );

        final response = await http.post(
          Uri.parse('http://localhost:3001/botoes'),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode(botao.toJson()),
        );

        if (response.statusCode == 200) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Botão salvo com sucesso!')));
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Erro ao salvar botão')));
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione pelo menos um espaço')),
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
                controller: _descricaoController,
                decoration: InputDecoration(labelText: 'Descrição'),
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
              TextFormField(
                controller: _textoController,
                decoration: InputDecoration(labelText: 'Texto Auxiliar'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _acaoController,
                decoration: const InputDecoration(
                  labelText: 'Ação (gatilho da resposta)',
                ),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? 'Informe a ação'
                            : null,
              ),
              if (_espacos.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Selecionar Espaços',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Wrap(
                      children:
                          _espacos.map((e) {
                            final chatId = e['chatId']!;
                            return FilterChip(
                              label: Text(e['chatDesc']!),
                              selected: chatIdsSelecionados.contains(chatId),
                              onSelected: (bool selected) {
                                setState(() {
                                  if (selected) {
                                    chatIdsSelecionados.add(chatId);
                                  } else {
                                    chatIdsSelecionados.remove(chatId);
                                  }
                                });
                              },
                            );
                          }).toList(),
                    ),
                  ],
                ),
              const SizedBox(height: 20),
              Text('Botões'),
              ..._botoes
                  .map(
                    (b) => ListTile(
                      title: Text(b['texto']!),
                      subtitle: Text(b['acao']!),
                    ),
                  )
                  .toList(),
              ElevatedButton(
                onPressed: () async {
                  final textoController = TextEditingController();
                  final acaoController = TextEditingController();

                  await showDialog(
                    context: context,
                    builder:
                        (_) => AlertDialog(
                          title: Text('Novo Botão'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: textoController,
                                decoration: InputDecoration(labelText: 'Texto'),
                              ),
                              TextField(
                                controller: acaoController,
                                decoration: InputDecoration(labelText: 'Ação'),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _botoes.add({
                                    'texto': textoController.text,
                                    'acao': acaoController.text,
                                  });
                                });
                                Navigator.pop(context);
                              },
                              child: Text('Adicionar'),
                            ),
                          ],
                        ),
                  );
                },
                child: Text('Adicionar Botão'),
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
