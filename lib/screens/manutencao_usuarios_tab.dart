import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'espacos_popup.dart';

class ManutencaoUsuariosTab extends StatefulWidget {
  const ManutencaoUsuariosTab({super.key});

  @override
  State<ManutencaoUsuariosTab> createState() => _ManutencaoUsuariosTabState();
}

class _ManutencaoUsuariosTabState extends State<ManutencaoUsuariosTab> {
  final TextEditingController _pesquisaController = TextEditingController();
  List<Map<String, dynamic>> usuarios = [];
  final Set<int> modificados = {};
  final Map<int, bool> selecionados = {};
  final Map<int, TextEditingController> _nomeControllers = {};
  final Map<int, TextEditingController> _emailControllers = {};

  Future<void> buscarUsuarios() async {
    final texto = _pesquisaController.text.trim();
    final uri = Uri.parse('http://10.180.100.99:3001/usuarios?pesquisa=$texto');
    final response = await http.get(uri);

    if (response.statusCode == 200) {
      setState(() {
        usuarios = List<Map<String, dynamic>>.from(json.decode(response.body));
        modificados.clear();
        selecionados.clear();
        // Atualiza controladores de texto com os valores vindos do servidor
        _nomeControllers
          ..forEach((_, c) => c.dispose())
          ..clear();
        _emailControllers
          ..forEach((_, c) => c.dispose())
          ..clear();
        for (final usuario in usuarios) {
          final id = usuario['id'] as int;
          _nomeControllers[id] = TextEditingController(
            text: usuario['nome']?.toString() ?? '',
          );
          _emailControllers[id] = TextEditingController(
            text: usuario['email']?.toString() ?? '',
          );
        }
      });
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Erro ao buscar usuários')));
    }
  }

  void marcarModificado(int id) {
    setState(() {
      modificados.add(id);
      selecionados[id] = true;
    });
  }

  Future<void> salvarAlteracoes() async {
    final modificadosList =
        usuarios
            .where((u) => modificados.contains(u['id']))
            .map(
              (u) => {
                'id': u['id'],
                'nome': u['nome'],
                'email': u['email'],
                'senha': u['senha'],
                'admin': u['admin'],
                'status': u['status'],
                'chatIds': u['chatIds'] ?? [],
              },
            )
            .toList();

    final response = await http.put(
      Uri.parse('http://10.180.100.99:3001/usuarios'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(modificadosList),
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alterações salvas com sucesso')),
      );
      setState(() {
        modificados.clear();
        selecionados.clear();
      });
    } else {
      String msg = 'Erro ao salvar alterações';
      try {
        final body = json.decode(response.body);
        if (body is Map && body['erro'] != null) {
          msg = body['erro'].toString();
        }
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  void dispose() {
    _pesquisaController.dispose();
    for (final c in _nomeControllers.values) {
      c.dispose();
    }
    for (final c in _emailControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _pesquisaController,
                              decoration: const InputDecoration(
                                labelText: 'Pesquisar por nome ou email',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: buscarUsuarios,
                            child: const Text('Pesquisar'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child:
                            usuarios.isEmpty
                                ? const Center(
                                  child: Text('Nenhum usuário encontrado'),
                                )
                                : SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minWidth:
                                          MediaQuery.of(context).size.width,
                                    ),
                                    child: Column(
                                      children:
                                          usuarios.map((usuario) {
                                            final id = usuario['id'];
                                            final index = usuarios.indexOf(
                                              usuario,
                                            );

                                            return Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 4,
                                                    horizontal: 30,
                                                  ),
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color:
                                                    modificados.contains(id)
                                                        ? Colors.red.shade50
                                                        : Colors.white,
                                                border: Border.all(
                                                  color:
                                                      modificados.contains(id)
                                                          ? Colors.red
                                                          : Colors
                                                              .grey
                                                              .shade300,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  Checkbox(
                                                    value:
                                                        selecionados[id] ??
                                                        false,
                                                    onChanged: (val) {
                                                      setState(() {
                                                        selecionados[id] = val!;
                                                        if (val) {
                                                          modificados.add(id);
                                                        } else {
                                                          modificados.remove(
                                                            id,
                                                          );
                                                        }
                                                      });
                                                    },
                                                  ),
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 8,
                                                        ),
                                                    child: SizedBox(
                                                      width: 350,
                                                      child: TextField(
                                                        controller:
                                                            _nomeControllers[id],
                                                        decoration:
                                                            const InputDecoration(
                                                              labelText: 'Nome',
                                                            ),
                                                        onChanged: (val) {
                                                          usuarios[index]['nome'] =
                                                              val;
                                                          marcarModificado(id);
                                                        },
                                                      ),
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 8,
                                                        ),
                                                    child: SizedBox(
                                                      width: 300,
                                                      child: TextField(
                                                        controller:
                                                            _emailControllers[id],
                                                        decoration:
                                                            const InputDecoration(
                                                              labelText:
                                                                  'Email',
                                                            ),
                                                        onChanged: (val) {
                                                          usuarios[index]['email'] =
                                                              val;
                                                          marcarModificado(id);
                                                        },
                                                      ),
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 8,
                                                        ),
                                                    child: SizedBox(
                                                      width: 150,
                                                      child: TextField(
                                                        obscureText: true,
                                                        decoration:
                                                            const InputDecoration(
                                                              labelText:
                                                                  'Nova Senha',
                                                            ),
                                                        onChanged: (val) {
                                                          usuarios[index]['senha'] =
                                                              val;
                                                          marcarModificado(id);
                                                        },
                                                      ),
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          right: 8,
                                                        ),
                                                    child: ElevatedButton(
                                                      onPressed: () async {
                                                        final chatIds = List<
                                                          String
                                                        >.from(
                                                          usuario['chatIds'] ??
                                                              [],
                                                        );
                                                        final novos = await showDialog<
                                                          List<String>
                                                        >(
                                                          context: context,
                                                          builder:
                                                              (
                                                                _,
                                                              ) => EspacosPopup(
                                                                espacosAtuais:
                                                                    chatIds,
                                                                onSalvar: (
                                                                  novosEspacos,
                                                                ) {
                                                                  setState(() {
                                                                    usuarios[index]['chatIds'] =
                                                                        novosEspacos;
                                                                    marcarModificado(
                                                                      id,
                                                                    );
                                                                  });
                                                                },
                                                              ),
                                                        );
                                                        if (novos != null) {
                                                          setState(() {
                                                            usuarios[index]['chatIds'] =
                                                                novos;
                                                            marcarModificado(
                                                              id,
                                                            );
                                                          });
                                                        }
                                                      },
                                                      child: const Text(
                                                        'Espaços',
                                                      ),
                                                    ),
                                                  ),
                                                  Row(
                                                    children: [
                                                      const SizedBox(width: 12),
                                                      const Text('Admin'),
                                                      Switch(
                                                        value:
                                                            usuario['admin'] ==
                                                            true,
                                                        onChanged: (val) {
                                                          setState(() {
                                                            usuarios[index]['admin'] =
                                                                val;
                                                            marcarModificado(
                                                              id,
                                                            );
                                                          });
                                                        },
                                                      ),
                                                      const SizedBox(width: 12),
                                                      const Text('Ativo'),
                                                      Switch(
                                                        value:
                                                            usuario['status'] ==
                                                            true,
                                                        onChanged: (val) {
                                                          setState(() {
                                                            usuarios[index]['status'] =
                                                                val;
                                                            marcarModificado(
                                                              id,
                                                            );
                                                          });
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            );
                                          }).toList(),
                                    ),
                                  ),
                                ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton.icon(
          onPressed: modificados.isEmpty ? null : salvarAlteracoes,
          icon: const Icon(Icons.save),
          label: const Text('Salvar Alterações'),
        ),
      ),
    );
  }
}
