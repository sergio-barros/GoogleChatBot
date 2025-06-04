class LogResposta {
  final int? id;
  final String usuario;
  final String acaoLog;
  final int? respostaId;
  final String? dadosAnteriores;
  final String? dadosNovos;
  final String chatId;
  final DateTime dataHora;

  LogResposta({
    this.id,
    required this.usuario,
    required this.acaoLog,
    this.respostaId,
    this.dadosAnteriores,
    this.dadosNovos,
    required this.chatId,
    required this.dataHora,
  });

  factory LogResposta.fromJson(Map<String, dynamic> json) {
    return LogResposta(
      id: json['id'],
      usuario: json['usuario'],
      acaoLog: json['acaoLog'],
      respostaId: json['resposta_id'],
      dadosAnteriores: json['dados_anteriores'],
      dadosNovos: json['dados_novos'],
      chatId: json['chatId'],
      dataHora: DateTime.parse(json['data_hora']),
    );
  }
}
