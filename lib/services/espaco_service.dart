import 'dart:convert';
import 'package:http/http.dart' as http;
import '../global.dart';

class EspacoService {
  Future<List<Map<String, String>>> listarEspacosDoUsuario() async {
    final response = await http.get(
      Uri.parse('http://10.180.100.99:3001/espacos-do-usuario'),
      headers: {'X-User-Email': Global.usuarioEmail},
    );
    if (response.statusCode == 200) {
      final dados = json.decode(response.body);
      return (dados as List).map<Map<String, String>>((e) {
        final nome = (e['chatDesc'] ?? e['chatId']).toString();
        return {
          'chatId': e['chatId'].toString(),
          'nome': nome,
          'chatDesc': nome,
        };
      }).toList();
    } else {
      throw Exception('Erro ao buscar espaços');
    }
  }
}
