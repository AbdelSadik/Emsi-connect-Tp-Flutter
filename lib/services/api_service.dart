import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_mode.dart';
import '../models/chat_reply.dart';

/// Erreur lisible renvoyée par le backend FastAPI.
class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Communication avec le backend FastAPI (qui appelle Groq).
///
/// TP9 : chaque requête transporte le JWT Supabase de l'utilisateur connecté
/// (`Authorization: Bearer ...`). Le backend en déduit l'identité : le client
/// n'envoie jamais de `user_id`.
class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  Future<String> _accessToken({bool refresh = false}) async {
    final auth = Supabase.instance.client.auth;
    var session = auth.currentSession;

    if (refresh || session == null) {
      try {
        session = (await auth.refreshSession()).session;
      } on AuthException {
        throw const ApiException(
          'Session invalide ou expirée : reconnectez-vous.',
        );
      }
    }

    if (session == null) {
      throw const ApiException(
        'Session invalide ou expirée : reconnectez-vous.',
      );
    }

    return session.accessToken;
  }

  Map<String, String> _headers(String token) {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> _request(
    Future<http.Response> Function(Map<String, String> headers) call,
  ) async {
    final http.Response response;

    try {
      var token = await _accessToken();
      var result = await call(_headers(token))
          .timeout(const Duration(seconds: 70));

      if (result.statusCode == 401) {
        token = await _accessToken(refresh: true);
        result = await call(_headers(token))
            .timeout(const Duration(seconds: 70));
      }

      response = result;
    } on TimeoutException {
      throw const ApiException('Le serveur met trop de temps à répondre.');
    } on ApiException {
      rethrow;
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
    if (data is! Map<String, dynamic>) {
      throw const ApiException('Réponse du serveur invalide.');
    }
    return data;
  }

  Future<ChatReply> sendMessage(
    List<Map<String, String>> messages, {
    ChatMode mode = ChatMode.general,
    String? conversationId,
    double? latitude,
    double? longitude,
  }) async {
    final data = await _request(
      (headers) => http.post(
        Uri.parse('$baseUrl/chat'),
        headers: headers,
        body: jsonEncode({
          'messages': messages,
          'mode': mode.apiValue,
          'conversation_id': conversationId,
          'latitude': latitude,
          'longitude': longitude,
        }),
      ),
    );
    return ChatReply.fromJson(data);
  }

  /// Question unique sans conversation (utilisée par le quiz).
  Future<String> ask(String prompt) async {
    final data = await _request(
      (headers) => http.post(
        Uri.parse('$baseUrl/chat'),
        headers: headers,
        body: jsonEncode({
          'messages': [{'role': 'user', 'content': prompt}],
          'mode': 'general',
        }),
      ),
    );
    return data['answer'] as String;
  }

  /// Boutons « Confirmer » / « Annuler » d'une action proposée.
  Future<String> resolvePending(
    String actionId, {
    required bool confirm,
  }) async {
    final action = confirm ? 'confirm' : 'cancel';
    final data = await _request(
      (headers) => http.post(
        Uri.parse('$baseUrl/planning/actions/$actionId/$action'),
        headers: headers,
      ),
    );
    return data['answer'] as String;
  }

  /// Action en attente dans une conversation (restaurée à la réouverture).
  Future<PendingAction?> getPending(String conversationId) async {
    final data = await _request(
      (headers) => http.get(
        Uri.parse('$baseUrl/planning/pending')
            .replace(queryParameters: {'conversation_id': conversationId}),
        headers: headers,
      ),
    );
    final pending = data['pending_action'];
    return pending is Map<String, dynamic>
        ? PendingAction.fromJson(pending)
        : null;
  }
}
