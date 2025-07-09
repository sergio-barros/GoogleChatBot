import 'dart:convert';
import 'package:google_chat_bot/models/alerta.dart';
import 'package:http/http.dart' as http;
import '../models/logs.dart';
import '../models/resposta.dart';
import '../global.dart';
import 'api_helper.dart';

class ApiService {
  static const String baseUrl = 'http://10.180.100.99:3001';

  //LOGS

  static Future<List<LogResposta>> getLogs({String? chatId}) async {
    String url = '$baseUrl/logs';
    if (chatId != null && chatId.isNotEmpty) {
      url += '?chatId=$chatId';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
    if (response.statusCode == 200) {
      final List dados = jsonDecode(response.body);
      return dados.map((e) => LogResposta.fromJson(e)).toList();
    }
    throw Exception(parseErrorMessage(response, 'Erro ao buscar logs'));
  }

  //ALERTAS
  static Future<List<Alerta>> getAlertas({String? chatId}) async {
    String url = '$baseUrl/alertas';
    if (chatId != null && chatId.isNotEmpty) {
      url += '?chatId=$chatId';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(response.body);
      return dados.map((e) => Alerta.fromJson(e)).toList();
    }
    throw Exception(parseErrorMessage(response, 'Erro ao buscar alertas'));
  }

  //RESPOSTAS
  static Future<List<Resposta>> getRespostas({String? chatId}) async {
    String url = '$baseUrl/respostas';
    if (chatId != null && chatId.isNotEmpty) {
      url += '?chatId=$chatId';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(response.body);
      return dados.map((e) => Resposta.fromJson(e)).toList();
    }
    throw Exception(parseErrorMessage(response, 'Erro ao buscar respostas'));
  }

  static Future<void> addResposta(Resposta r) async {
    final response = await http.post(
      Uri.parse('$baseUrl/respostas'),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(r.toJson()),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(
        parseErrorMessage(response, 'Erro ao cadastrar resposta'),
      );
    }
  }

  static Future<void> editResposta(Resposta r) async {
    final response = await http.put(
      Uri.parse('$baseUrl/respostas/${r.id}'),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(r.toJson()),
    );
    if (response.statusCode != 200) {
      throw Exception(
        parseErrorMessage(response, 'Erro ao atualizar resposta'),
      );
    }
  }

  static Future<void> deleteResposta(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/respostas/$id'),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
    if (response.statusCode != 200) {
      throw Exception(parseErrorMessage(response, 'Erro ao excluir resposta'));
    }
  }
}
