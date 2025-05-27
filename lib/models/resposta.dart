class Resposta {
  int? id;
  String tipo;
  String gatilho;
  String resposta;
  int? proximo;
  String? chatId;

  Resposta({
    this.id,
    required this.tipo,
    required this.gatilho,
    required this.resposta,
    this.proximo,
    this.chatId,
  });

  factory Resposta.fromJson(Map<String, dynamic> json) {
    return Resposta(
      id: json['id'],
      tipo: json['tipo'],
      gatilho: json['gatilho'],
      resposta: json['resposta'],
      proximo: json['proximo'],
      chatId: json['chatId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tipo': tipo,
      'gatilho': gatilho,
      'resposta': resposta,
      'proximo': proximo,
      'chatId': chatId,
    };
  }
}
