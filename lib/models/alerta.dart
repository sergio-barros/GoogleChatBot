class Alerta {
  final int? id;
  final String mensagem;
  final String horario;
  final String recorrencia;
  final int? intervalo;
  final String? dataFim;
  final int? qtdMaxima;
  final String? chatId;

  Alerta({
    this.id,
    required this.mensagem,
    required this.horario,
    required this.recorrencia,
    this.intervalo,
    this.dataFim,
    this.qtdMaxima,
    this.chatId,
  });

  factory Alerta.fromJson(Map<String, dynamic> json) => Alerta(
    id: json['id'],
    mensagem: json['mensagem'],
    horario: json['horario'],
    recorrencia: json['recorrencia'],
    intervalo: json['intervalo'],
    dataFim: json['data_fim'],
    qtdMaxima: json['qtd_maxima'],
    chatId: json['chatId'],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'mensagem': mensagem,
    'horario': horario,
    'recorrencia': recorrencia,
    'intervalo': intervalo,
    'data_fim': dataFim,
    'qtd_maxima': qtdMaxima,
    'chatId': chatId,
  };
}
