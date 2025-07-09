import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/botao_model.dart';
import '../global.dart';
import 'api_helper.dart';

class BotaoService {
  final String? chatId;

  BotaoService({this.chatId});

  String get baseUrl => 'http://10.180.100.99:3001';

  Future<List<BotaoModel>> listar() async {
    final uri =
        chatId != null && chatId!.isNotEmpty
            ? Uri.parse('$baseUrl/botoes?chatId=$chatId')
            : Uri.parse('$baseUrl/botoes');
    final response = await http.get(
      uri,
      headers: {'X-User-Email': Global.usuarioEmail},
    );

    //final response = await http.get(uri);

    final contentType = response.headers['content-type'] ?? '';
    if (response.statusCode == 200 &&
        contentType.contains('application/json')) {
      final lista = jsonDecode(response.body) as List;
      return lista.map((e) => BotaoModel.fromJson(e)).toList();
    } else {
      print("❌ Conteúdo inválido: ${response.body}");
      throw Exception('Erro: resposta inválida da API');
    }
  }

  Future<void> salvar(BotaoModel botao) async {
    print("ID: ${botao.id}");
    final uri =
        botao.id == null
            ? Uri.parse('$baseUrl/botoes')
            : Uri.parse('$baseUrl/botoes/${botao.id}');

    final Map<String, dynamic> jsonMap = botao.toJson();
    /*  if (botao.id != null) {
      jsonMap['chatId'] = botao.chatId.isNotEmpty ? botao.chatId : '';
      jsonMap.remove('chatIds');
    } */

    final body = jsonEncode(jsonMap);
    final headers = {'Content-Type': 'application/json'};

    final response =
        botao.id == null
            ? await http.post(uri, body: body, headers: headers)
            : await http.put(uri, body: body, headers: headers);

    if (response.statusCode != 200) {
      throw Exception(
        parseErrorMessage(response, 'Erro ao salvar ou atualizar botão'),
      );
    }
  }

  Future<List<String>> listarAcoes() async {
    final response = await http.get(
      Uri.parse('http://10.180.100.99:3001/botoes/acoes'),
    );
    if (response.statusCode == 200) {
      final List jsonList = jsonDecode(response.body);
      return jsonList.cast<String>();
    }
    throw Exception(parseErrorMessage(response, 'Erro ao carregar ações'));
  }

  Future<void> excluir(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/botoes/$id'));
    if (response.statusCode != 200) {
      throw Exception(parseErrorMessage(response, 'Erro ao excluir botão'));
    }
  }
}
