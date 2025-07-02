import 'package:flutter/material.dart';
import '../models/alerta.dart';
import '../services/alerta_service.dart';
import '../services/api_service.dart';
import '../services/espaco_service.dart';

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
  List<int> diasSelecionados = [];
  String? _chatSelecionado;
  List<Map<String, String>> _espacos = [];

  @override
  void initState() {
    super.initState();
    _carregarEspacos();
  }

  // ignore: unused_field
  List<Alerta> _alertas = [];

  Future<void> _carregarEspacos() async {
    final dados = await EspacoService().listarEspacosDoUsuario();
    setState(() {
      _espacos = dados;
    });
  }

  Future<void> _carregarAlertas() async {
    final alertas = await ApiService.getAlertas(chatId: _chatSelecionado);
    setState(() {
      _alertas = alertas;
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

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (_) {
        String? chatIdSelecionadoForm = alerta?.chatId;

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(alerta == null ? 'Novo Alerta' : 'Editar Alerta'),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: formKey, // ✅ Aqui vai o formKey
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: mensagemCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Mensagem',
                        filled: true,
                        border: OutlineInputBorder(),
                      ),
                      maxLines: null,
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Mensagem obrigatória'
                                  : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: horarioCtrl,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Horário',
                        filled: true,
                        border: OutlineInputBorder(),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          builder: (context, child) {
                            return MediaQuery(
                              data: MediaQuery.of(
                                context,
                              ).copyWith(alwaysUse24HourFormat: true),
                              child: child!,
                            );
                          },
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (picked != null) {
                          final horaFormatada =
                              '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                          horarioCtrl.text = horaFormatada;
                        }
                      },
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? 'Horário obrigatório'
                                  : null,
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
                              if (value == 'semanal' || value == 'mensal') ...[
                                TextFormField(
                                  controller: intervaloCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Intervalo (ex: 1)',
                                    filled: true,
                                    border: OutlineInputBorder(),
                                  ),
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty)
                                      return null;
                                    final n = int.tryParse(value);
                                    if (n == null || n <= 0)
                                      return 'Informe um número válido';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (value == 'semanal') ...[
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
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: inicioDataCtrl,
                                readOnly: true,
                                decoration: const InputDecoration(
                                  labelText: 'Inicia em',
                                  filled: true,
                                  border: OutlineInputBorder(),
                                ),
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: DateTime.now().subtract(
                                      const Duration(days: 365),
                                    ),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 365 * 5),
                                    ),
                                  );
                                  if (picked != null) {
                                    inicioDataCtrl.text =
                                        picked.toIso8601String().split('T')[0];
                                  }
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: encerramentoDataCtrl,
                                readOnly: true,
                                decoration: const InputDecoration(
                                  labelText: 'Encerrar em',
                                  filled: true,
                                  border: OutlineInputBorder(),
                                ),
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime.now(),
                                    firstDate: DateTime.now().subtract(
                                      const Duration(days: 365),
                                    ),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 365 * 5),
                                    ),
                                  );
                                  if (picked != null) {
                                    encerramentoDataCtrl.text =
                                        picked.toIso8601String().split('T')[0];
                                  }
                                },
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: encerramentoQtdCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Encerrar após X repetições',
                                  filled: true,
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty)
                                    return null;
                                  final n = int.tryParse(value);
                                  if (n == null || n <= 0)
                                    return 'Informe um número válido';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: chatIdSelecionadoForm,
                                decoration: const InputDecoration(
                                  labelText: 'Espaço',
                                ),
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
                            ],
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                if (tipoRecorrencia.value == 'semanal' &&
                    diasSelecionados.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Selecione pelo menos um dia da semana'),
                    ),
                  );
                  return;
                }
                if (!formKey.currentState!.validate()) return;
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
                  chatId: chatIdSelecionadoForm,
                );

                try {
                  if (alerta == null) {
                    await AlertaService.adicionarAlerta(novo.toJson());
                  } else {
                    await AlertaService.atualizarAlerta(
                      alerta.id!,
                      novo.toJson(),
                    );
                  }

                  if (context.mounted) {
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
                  try {
                    await AlertaService.excluirAlerta(id);
                    _carregarAlertas();
                    if (context.mounted) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Alerta excluído!')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(e.toString())));
                    }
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
        future: ApiService.getAlertas(chatId: _chatSelecionado),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || snapshot.data == null) {
            return const Center(child: Text('Erro ao carregar alertas'));
          }

          final dados = snapshot.data!;

          return Center(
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
                          _carregarAlertas();
                        },
                      ),
                    ),
                  Expanded(
                    child:
                        dados.isEmpty
                            ? const Center(
                              child: Text('Nenhum alerta cadastrado.'),
                            )
                            : ListView.builder(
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
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: ListTile(
                                    title: Text(
                                      alerta.mensagem,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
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
                                          icon: const Icon(
                                            Icons.edit,
                                            color: Colors.blue,
                                          ),
                                          onPressed:
                                              () => _exibirFormulario(
                                                alerta: alerta,
                                              ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete,
                                            color: Colors.red,
                                          ),
                                          onPressed:
                                              () => _confirmarExclusao(
                                                alerta.id!,
                                              ),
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
