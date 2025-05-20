import 'package:flutter/material.dart';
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

class RespostaListPageState extends State<RespostaListPage> {
  late Future<List<Resposta>> _respostas;

  @override
  void initState() {
    super.initState();
    _loadRespostas();
  }

  void _loadRespostas() {
    setState(() {
      _respostas = ApiService.getRespostas();
    });
  }

  void _showFormDialog({Resposta? respostaExistente}) async {
    final gatilhoCtrl = TextEditingController(
      text: respostaExistente?.gatilho ?? '',
    );
    final respostaCtrl = TextEditingController(
      text: respostaExistente?.resposta ?? '',
    );
    int? proximoSelecionado = respostaExistente?.proximo;

    final todasRespostas = await ApiService.getRespostas();
    String tipoSelecionado = respostaExistente?.tipo ?? '';

    final formKey = GlobalKey<FormState>();
    if (!mounted) return;
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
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
                      value: tipoSelecionado,
                      decoration: const InputDecoration(
                        labelText: 'Tipo',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: '', child: Text('')),
                        DropdownMenuItem(
                          value: 'comando',
                          child: Text('comando'),
                        ),
                        DropdownMenuItem(
                          value: 'palavra',
                          child: Text('palavra'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            tipoSelecionado = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: gatilhoCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Gatilho',
                        border: OutlineInputBorder(),
                      ),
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
                    if (tipoSelecionado == 'comando')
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
                            (value) =>
                                setState(() => proximoSelecionado = value),
                      ),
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
                    proximo: proximoSelecionado,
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
          ),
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
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () {
              Global.usuarioEmail = '';
              Global.usuarioNome = '';
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Resposta>>(
        future: _respostas,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Erro ao carregar dados'));
          }
          final data = snapshot.data!;
          if (data.isEmpty) {
            return const Center(child: Text('Nenhuma resposta cadastrada.'));
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: data.length,
                itemBuilder: (_, i) {
                  final r = data[i];
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text(
                        '${r.tipo} → ${r.gatilho}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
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
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed:
                                () => _showFormDialog(respostaExistente: r),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _confirmDelete(r.id!),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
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
