import 'dart:convert';

class BotaoModel {
  final int? id;
  final String nome;
  final String? descricao;
  final String? chatId;
  final String texto;
  final List<Map<String, String>> botoes;
  final Map<String, dynamic> resposta;
  final String? acao;

  BotaoModel({
    this.id,
    required this.nome,
    this.descricao,
    required this.chatId,
    required this.texto,
    required this.botoes,
    required this.resposta,
    this.acao,
  });

  factory BotaoModel.fromJson(Map<String, dynamic> json) {
    return BotaoModel(
      id: json['id'],
      nome: json['nome'],
      descricao: json['descricao'],
      chatId: json['chatId'],
      texto: json['texto'] ?? '',
      botoes:
          (json['botoes'] != null)
              ? List<Map<String, String>>.from(
                (json['botoes'] as List).map(
                  (e) => Map<String, String>.from(e),
                ),
              )
              : [],
      resposta:
          json['resposta'] is String
              ? jsonDecode(json['resposta'])
              : json['resposta'] ?? {},
      acao: json['acao'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'descricao': descricao,
      'texto': texto,
      'botoes': botoes,
      'resposta': resposta,
      'acao': acao,
      'chatId': chatId,
    };
  }

  BotaoModel copiar() {
    return BotaoModel(
      nome: nome,
      descricao: descricao,
      chatId: chatId,
      texto: texto,
      botoes: List<Map<String, String>>.from(botoes),
      resposta: Map<String, dynamic>.from(resposta),
      acao: acao,
    );
  }
}
