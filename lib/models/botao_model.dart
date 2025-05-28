import 'dart:convert';

class BotaoModel {
  final int? id;
  final String nome;
  final String? descricao;
  final List<String> chatIds;
  final String texto;
  final List<String> botoes;

  BotaoModel({
    this.id,
    required this.nome,
    this.descricao,
    required this.chatIds,
    required this.texto,
    required this.botoes,
  });

  /// Fábrica para converter JSON para BotaoModel
  factory BotaoModel.fromJson(Map<String, dynamic> json) {
    final respostaRaw = json['resposta'];
    Map<String, dynamic> respostaMap = {};

    if (respostaRaw is String) {
      try {
        respostaMap = jsonDecode(respostaRaw);
      } catch (_) {
        respostaMap = {};
      }
    } else if (respostaRaw is Map<String, dynamic>) {
      respostaMap = respostaRaw;
    }

    // Ajuste: compatibilidade com campo 'chatId' (único) vindo da API
    final chatIdRaw = json['chatIds'] ?? json['chatId'];
    final chatIdsList =
        chatIdRaw is List
            ? List<String>.from(chatIdRaw)
            : [chatIdRaw?.toString() ?? ''];

    return BotaoModel(
      id: json['id'],
      nome: json['nome'],
      descricao: json['descricao'],
      chatIds: chatIdsList,
      texto: respostaMap['texto'] ?? '',
      botoes: List<String>.from(respostaMap['botoes'] ?? []),
    );
  }

  /// Conversão para JSON
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'nome': nome,
      'descricao': descricao,
      'chatIds': chatIds,
      'resposta': {'texto': texto, 'botoes': botoes},
    };
  }

  /// Método utilitário para duplicação
  BotaoModel copiar() {
    return BotaoModel(
      nome: nome,
      descricao: descricao,
      chatIds: List<String>.from(chatIds),
      texto: texto,
      botoes: List<String>.from(botoes),
    );
  }
}
