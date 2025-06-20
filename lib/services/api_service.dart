import 'dart:convert';
import 'package:google_chat_bot/models/alerta.dart';
import 'package:http/http.dart' as http;
import '../models/logs.dart';
import '../models/resposta.dart';
import '../global.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3001';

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
    } else {
      throw Exception('Erro ao buscar logs');
    }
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
    } else {
      throw Exception('Erro ao buscar alertas');
    }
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
    } else {
      throw Exception('Erro ao buscar respostas');
    }
  }

  static Future<void> addResposta(Resposta r) async {
    await http.post(
      Uri.parse('$baseUrl/respostas'),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(r.toJson()),
    );
  }

  static Future<void> editResposta(Resposta r) async {
    await http.put(
      Uri.parse('$baseUrl/respostas/${r.id}'),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(r.toJson()),
    );
  }

  static Future<void> deleteResposta(int id) async {
    await http.delete(
      Uri.parse('$baseUrl/respostas/$id'),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
  }
}
