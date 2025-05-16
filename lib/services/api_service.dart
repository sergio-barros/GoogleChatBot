import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/resposta.dart';
import '../global.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3001/respostas';

  static Future<List<Resposta>> getRespostas() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      final List<dynamic> dados = jsonDecode(response.body);
      return dados.map((e) => Resposta.fromJson(e)).toList();
    } else {
      throw Exception('Erro ao buscar respostas');
    }
  }

  static Future<void> addResposta(Resposta r) async {
    await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(r.toJson()),
    );
  }

  static Future<void> editResposta(Resposta r) async {
    await http.put(
      Uri.parse('$baseUrl/${r.id}'),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(r.toJson()),
    );
  }

  static Future<void> deleteResposta(int id) async {
    await http.delete(
      Uri.parse('$baseUrl/$id'),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
  }
}
