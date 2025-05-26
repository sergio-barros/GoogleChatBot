class LogResposta {
  final int? id;
  final String usuario;
  final String acao;
  final int? respostaId;
  final String? dadosAnteriores;
  final String? dadosNovos;
  final String chatId;
  final DateTime dataHora;

  LogResposta({
    this.id,
    required this.usuario,
    required this.acao,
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
      acao: json['acao'],
      respostaId: json['resposta_id'],
      dadosAnteriores: json['dados_anteriores'],
      dadosNovos: json['dados_novos'],
      chatId: json['chatId'],
      dataHora: DateTime.parse(json['data_hora']),
    );
  }
}
