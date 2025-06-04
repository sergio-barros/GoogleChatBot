import 'dart:convert';

class BotaoModel {
  final int? id;
  final String nome;
  final String? descricao;
  final List<String> chatIds;
  final String texto;
  final List<Map<String, String>> botoes;
  final Map<String, dynamic> resposta;
  final String? acao;

  BotaoModel({
    this.id,
    required this.nome,
    this.descricao,
    required this.chatIds,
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
      chatIds:
          (json['chatId'] is List)
              ? List<String>.from(json['chatId'])
              : [json['chatId']?.toString() ?? ''],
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
      if (id != null) 'id': id,
      'nome': nome,
      'descricao': descricao,
      'chatIds': chatIds,
      'texto': texto,
      'botoes': botoes,
      'resposta': resposta,
      'acao': acao,
    };
  }

  BotaoModel copiar() {
    return BotaoModel(
      nome: nome,
      descricao: descricao,
      chatIds: List<String>.from(chatIds),
      texto: texto,
      botoes: List<Map<String, String>>.from(botoes),
      resposta: Map<String, dynamic>.from(resposta),
      acao: acao,
    );
  }
}
