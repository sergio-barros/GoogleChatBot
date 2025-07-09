import 'dart:convert';
import 'package:http/http.dart' as http;
import '../global.dart';
import 'api_helper.dart';

class AlertaService {
  static const String baseUrl = 'http://10.180.100.99:3001/alertas';

  static Future<bool> adicionarAlerta(Map<String, dynamic> alerta) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(alerta),
    );

    if (response.statusCode == 200 || response.statusCode == 201) return true;

    throw Exception(parseErrorMessage(response, 'Erro ao adicionar alerta'));
  }

  static Future<List<Map<String, dynamic>>> listarAlertas() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
    if (response.statusCode == 200) {
      final List dados = jsonDecode(response.body);
      return dados.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    throw Exception('Erro ao listar alertas');
  }

  static Future<bool> excluirAlerta(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/$id'),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
    if (response.statusCode == 200) return true;
    throw Exception(parseErrorMessage(response, 'Erro ao excluir alerta'));
  }

  static Future<bool> atualizarAlerta(
    int id,
    Map<String, dynamic> alerta,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {
        'Content-Type': 'application/json',
        'X-User-Email': Global.usuarioEmail,
      },
      body: jsonEncode(alerta),
    );
    if (response.statusCode == 200) return true;
    throw Exception(parseErrorMessage(response, 'Erro ao atualizar alerta'));
  }
}
