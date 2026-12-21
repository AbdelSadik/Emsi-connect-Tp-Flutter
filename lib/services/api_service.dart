import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Erreur lisible renvoyée par le backend FastAPI.
class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Communication avec le backend FastAPI (qui appelle Groq).
class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  Future<String> sendMessage(List<Map<String, String>> messages) async {
    final http.Response response;

    try {
      response = await http
          .post(
            Uri.parse('$baseUrl/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'messages': messages}),
          )
          .timeout(const Duration(seconds: 70));
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } catch (_) {
      throw const ApiException(
        'Impossible de joindre le serveur FastAPI. Est-il démarré ?',
      );
    }

    // Décodage UTF-8 explicite : sans cela, les accents peuvent être
    // mal affichés (le package http suppose latin-1 sans charset).
    final body = utf8.decode(response.bodyBytes);

    if (response.statusCode != 200) {
      var detail = 'Erreur API (${response.statusCode})';
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map && decoded['detail'] is String) {
          detail = decoded['detail'] as String;
        }
      } catch (_) {}
      throw ApiException(detail);
    }

    final data = jsonDecode(body);
    return data['answer'] as String;
  }
}
