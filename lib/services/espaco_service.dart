import 'dart:convert';
import 'package:http/http.dart' as http;

class EspacoService {
  Future<List<Map<String, String>>> listarEspacosDoUsuario() async {
    final response = await http.get(
      Uri.parse('http://localhost:3001/espacos-do-usuario'),
    );
    if (response.statusCode == 200) {
      final dados = json.decode(response.body);
      return (dados as List).map<Map<String, String>>((e) {
        return {
          'chatId': e['chatId'].toString(),
          'nome': (e['chatDesc'] ?? e['chatId']).toString(),
        };
      }).toList();
    } else {
      throw Exception('Erro ao buscar espaços');
    }
  }
}
