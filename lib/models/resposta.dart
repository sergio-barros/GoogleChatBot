import 'dart:convert';

class Resposta {
  int? id;
  String tipo;
  String gatilho;
  final dynamic resposta;
  List<String> botoes;
  int? botaoId;
  int? proximo;
  String? chatId;

  Resposta({
    this.id,
    required this.tipo,
    required this.gatilho,
    required this.resposta,
    this.botoes = const [],
    this.botaoId,
    this.proximo,
    this.chatId,
  });

  factory Resposta.fromJson(Map<String, dynamic> json) {
    String tipo = json['tipo'];

    return Resposta(
      id: json['id'],
      tipo: tipo,
      gatilho: json['gatilho'],
      resposta: json['resposta'],
      proximo: json['proximo'],
      chatId: json['chatId'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tipo': tipo,
      'gatilho': gatilho,
      'resposta': resposta is String ? resposta : jsonEncode(resposta),
      if (botaoId != null) 'botaoId': botaoId,
      'proximo': proximo,
      'chatId': chatId,
    };
  }
}
