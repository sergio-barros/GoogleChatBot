import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../models/logs.dart';
import '../services/api_service.dart';

class LogPage extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  String? _chatSelecionado;
  List<Map<String, String>> _espacos = [];

  @override
  void initState() {
    super.initState();
    _carregarEspacos();
  }

  Future<void> _carregarEspacos() async {
    final response = await http.get(
      Uri.parse('http://10.180.100.99:3001/espacos-do-usuario'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Logs de Respostas'), centerTitle: true),
      body: Column(
        children: [
          if (_espacos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                },
              ),
            ),
          Expanded(
            child: FutureBuilder<List<LogResposta>>(
              future: ApiService.getLogs(chatId: _chatSelecionado),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError || snapshot.data == null) {
                  return const Center(child: Text('Erro ao carregar logs'));
                }

                if (snapshot.hasError) {
                  return const Center(child: Text('Erro ao carregar logs'));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final logs = snapshot.data!;

                if (logs.isEmpty) {
                  return const Center(child: Text('Nenhum log registrado.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: logs.length,
                  itemBuilder: (_, i) {
                    final log = logs[i];
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        title: Text('${log.acaoLog} por ${log.usuario}'),
                        subtitle: Text(
                          'Resposta ID: ${log.respostaId ?? "-"}\n'
                          'Anterior: ${log.dadosAnteriores ?? "-"}\n'
                          'Novo: ${log.dadosNovos ?? "-"}',
                        ),
                        isThreeLine: true,
                        trailing: Text(
                          log.dataHora.toString(),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
