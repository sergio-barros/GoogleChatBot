import 'dart:convert';
import 'package:http/http.dart' as http;

String parseErrorMessage(http.Response response, String defaultMessage) {
  try {
    final data = jsonDecode(response.body);
    if (data is Map<String, dynamic>) {
      if (data['erro'] != null) return data['erro'].toString();
      if (data['mensagem'] != null) return data['mensagem'].toString();
    }
  } catch (_) {}
  return defaultMessage;
}
