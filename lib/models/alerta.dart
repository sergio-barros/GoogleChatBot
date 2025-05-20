class Alerta {
  int? id;
  String mensagem;
  String horario;
  String recorrencia;
  int? intervalo;
  DateTime? dataInicio;
  DateTime? dataFim;
  int? qtdMaxima;
  String? chatId;
  String? diasSemana;

  Alerta({
    this.id,
    required this.mensagem,
    required this.horario,
    required this.recorrencia,
    this.intervalo,
    this.dataInicio,
    this.dataFim,
    this.qtdMaxima,
    this.chatId,
    this.diasSemana,
  });

  factory Alerta.fromJson(Map<String, dynamic> json) {
    return Alerta(
      id: json['id'],
      mensagem: json['mensagem'],
      horario: json['horario'],
      recorrencia: json['recorrencia'],
      intervalo: json['intervalo'],
      dataInicio:
          json['dataInicio'] != null
              ? DateTime.tryParse(json['dataInicio'])
              : null,
      dataFim:
          json['dataFim'] != null ? DateTime.tryParse(json['dataFim']) : null,
      qtdMaxima: json['qtdMaxima'],
      chatId: json['chatId'],
      diasSemana: json['dias_semana'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'mensagem': mensagem,
    'horario': horario,
    'recorrencia': recorrencia,
    'intervalo': intervalo,
    'dataInicio': dataInicio?.toIso8601String(),
    'dataFim': dataFim?.toIso8601String(),
    'qtdMaxima': qtdMaxima,
    'chatId': chatId,
    'dias_semana': diasSemana,
  };
}
