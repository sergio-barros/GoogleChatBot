import 'package:flutter/material.dart';
import '../models/alerta.dart';
import '../services/alerta_service.dart';

const Map<int, String> nomesDias = {
  1: 'Seg',
  2: 'Ter',
  3: 'Qua',
  4: 'Qui',
  5: 'Sex',
  6: 'Sáb',
  7: 'Dom',
};

class AlertaPage extends StatefulWidget {
  const AlertaPage({super.key});

  @override
  State<AlertaPage> createState() => _AlertaPageState();
}

class _AlertaPageState extends State<AlertaPage> {
  late Future<List<Alerta>> _alertas;
  List<int> diasSelecionados = [];

  @override
  void initState() {
    super.initState();
    _carregarAlertas();
  }

  void _carregarAlertas() {
    setState(() {
      _alertas = AlertaService.listarAlertas().then(
        (lista) => lista.map((e) => Alerta.fromJson(e)).toList(),
      );
    });
  }

  void _exibirFormulario({Alerta? alerta}) {
    final mensagemCtrl = TextEditingController(text: alerta?.mensagem ?? '');
    final horarioCtrl = TextEditingController(text: alerta?.horario ?? '');
    final tipoRecorrencia = ValueNotifier<String>(
      alerta?.recorrencia ?? 'nenhum',
    );
    final intervaloCtrl = TextEditingController(
      text: alerta?.intervalo?.toString() ?? '',
    );
    final inicioDataCtrl = TextEditingController(
      text:
          alerta?.dataInicio != null
              ? alerta!.dataInicio!.toIso8601String().split('T').first
              : '',
    );

    final encerramentoDataCtrl = TextEditingController(
      text:
          alerta?.dataFim != null
              ? alerta!.dataFim!.toIso8601String().split('T').first
              : '',
    );

    final encerramentoQtdCtrl = TextEditingController(
      text: alerta?.qtdMaxima?.toString() ?? '',
    );

    if (alerta != null &&
        alerta.diasSemana != null &&
        diasSelecionados.isEmpty) {
      diasSelecionados =
          alerta.diasSemana!
              .split(',')
              .map((e) => int.tryParse(e))
              .whereType<int>()
              .toList();
    }

    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(alerta == null ? 'Novo Alerta' : 'Editar Alerta'),
            content: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: mensagemCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Mensagem',
                        filled: true,
                        border: OutlineInputBorder(),
                      ),
                      maxLines: null,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: horarioCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Horário (HH:mm)',
                        filled: true,
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.datetime,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: tipoRecorrencia.value,
                      decoration: const InputDecoration(
                        labelText: 'Recorrência',
                        filled: true,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'nenhum',
                          child: Text('Nenhuma'),
                        ),
                        DropdownMenuItem(
                          value: 'diario',
                          child: Text('Diário'),
                        ),
                        DropdownMenuItem(
                          value: 'semanal',
                          child: Text('A cada X semanas'),
                        ),
                        DropdownMenuItem(
                          value: 'mensal',
                          child: Text('A cada X meses'),
                        ),
                      ],
                      onChanged:
                          (val) => tipoRecorrencia.value = val ?? 'nenhum',
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<String>(
                      valueListenable: tipoRecorrencia,
                      builder:
                          (context, value, _) => Column(
                            children: [
                              if (value == 'semanal' || value == 'mensal')
                                Column(
                                  children: [
                                    TextField(
                                      controller: intervaloCtrl,
                                      decoration: const InputDecoration(
                                        labelText: 'Intervalo (ex: 1)',
                                        filled: true,
                                        border: OutlineInputBorder(),
                                      ),
                                      keyboardType: TextInputType.number,
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                ),
                              if (value == 'semanal') ...[
                                const SizedBox(height: 12),
                                const Text("Dias da Semana"),
                                StatefulBuilder(
                                  builder: (context, setLocalState) {
                                    return Column(
                                      children:
                                          [1, 2, 3, 4, 5, 6, 7].map((dia) {
                                            final label = nomesDias[dia] ?? '';
                                            return CheckboxListTile(
                                              title: Text(label),
                                              value: diasSelecionados.contains(
                                                dia,
                                              ),
                                              onChanged: (bool? selected) {
                                                setLocalState(() {
                                                  if (selected == true &&
                                                      !diasSelecionados
                                                          .contains(dia)) {
                                                    diasSelecionados.add(dia);
                                                  } else if (selected ==
                                                          false &&
                                                      diasSelecionados.contains(
                                                        dia,
                                                      )) {
                                                    diasSelecionados.remove(
                                                      dia,
                                                    );
                                                  }
                                                });
                                              },
                                            );
                                          }).toList(),
                                    );
                                  },
                                ),
                              ],
                              TextField(
                                controller: inicioDataCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Inicia em (yyyy-mm-dd)',
                                  filled: true,
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.datetime,
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: encerramentoDataCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Encerrar em (yyyy-mm-dd)',
                                  filled: true,
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.datetime,
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: encerramentoQtdCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Encerrar após X repetições',
                                  filled: true,
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.number,
                              ),
                            ],
                          ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  final novo = Alerta(
                    id: alerta?.id,
                    mensagem: mensagemCtrl.text.trim(),
                    horario: horarioCtrl.text.trim(),
                    recorrencia: tipoRecorrencia.value,
                    intervalo: int.tryParse(intervaloCtrl.text.trim()),
                    dataInicio: DateTime.tryParse(inicioDataCtrl.text),
                    dataFim: DateTime.tryParse(encerramentoDataCtrl.text),
                    qtdMaxima: int.tryParse(encerramentoQtdCtrl.text.trim()),
                    diasSemana: diasSelecionados.join(","),
                  );
                  if (alerta == null) {
                    await AlertaService.adicionarAlerta(novo.toJson());
                  } else {
                    await AlertaService.atualizarAlerta(
                      alerta.id!,
                      novo.toJson(),
                    );
                  }
                  if (context.mounted) {
                    if (!mounted) return;
                    Navigator.pop(context);
                    _carregarAlertas();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          alerta == null
                              ? 'Alerta criado!'
                              : 'Alerta atualizado!',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                child: const Text('Salvar'),
              ),
            ],
          ),
    );
  }

  void _confirmarExclusao(int id) {
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Excluir Alerta'),
            content: const Text('Deseja realmente excluir este alerta?'),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await AlertaService.excluirAlerta(id);
                  _carregarAlertas();
                  if (context.mounted) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Alerta excluído!')),
                    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas Programados')),
      body: FutureBuilder<List<Alerta>>(
        future: _alertas,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const Center(child: Text('Erro ao carregar alertas'));
          }
          final dados = snapshot.data!;
          if (dados.isEmpty) {
            return const Center(child: Text('Nenhum alerta cadastrado.'));
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: dados.length,
                itemBuilder: (_, i) {
                  final alerta = dados[i];

                  final diasTexto =
                      alerta.recorrencia == 'semanal' &&
                              alerta.diasSemana != null
                          ? alerta.diasSemana!
                              .split(',')
                              .map((e) => int.tryParse(e))
                              .whereType<int>()
                              .map((d) => nomesDias[d] ?? '')
                              .where((nome) => nome.isNotEmpty)
                              .join(', ')
                          : null;

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: ListTile(
                      title: Text(
                        alerta.mensagem,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Horário: ${alerta.horario} | Recorrência: ${alerta.recorrencia}'
                        '${diasTexto != null ? " | Dias: $diasTexto" : ""}',
                        style: const TextStyle(height: 1.4),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _exibirFormulario(alerta: alerta),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _confirmarExclusao(alerta.id!),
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
        onPressed: () => _exibirFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Novo Alerta'),
        tooltip: 'Novo Alerta',
      ),
    );
  }
}
