import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/message.dart';
import '../providers/chat_providers.dart';
import '../services/api_service.dart';

class ChatState {
  final List<Message> messages;
  final bool isLoading;
  final bool isSending;
  final String? error;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.error,
  });
}

class ChatViewModel extends Notifier<ChatState> {
  final String conversationId;

  ChatViewModel(this.conversationId);

  @override
  ChatState build() {
    return const ChatState();
  }

  Future<void> loadMessages() async {
    state = ChatState(
      messages: state.messages,
      isLoading: true,
    );

    try {
      final repository = ref.read(chatRepositoryProvider);
      final messages = await repository.getMessages(conversationId);

      if (!ref.mounted) return;

      state = ChatState(messages: messages);
    } catch (e) {
      if (!ref.mounted) return;

      state = ChatState(
        messages: state.messages,
        error: 'Impossible de charger les messages.',
      );
    }
  }

  /// [documentMode] : true = Assistant EMSI (RAG). Le préfixe « @emsi » est
  /// ajouté automatiquement à la requête envoyée au backend ; le message
  /// enregistré dans Supabase reste tel que l'utilisateur l'a saisi.
  Future<void> sendMessage(String content, {bool documentMode = false}) async {
    content = content.trim();

    if (content.isEmpty || state.isSending || state.isLoading) {
      return;
    }

    final repository = ref.read(chatRepositoryProvider);
    final api = ref.read(apiServiceProvider);

    state = ChatState(
      messages: state.messages,
      isSending: true,
    );

    try {
      // 1. Enregistrer la question dans Supabase
      final userMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'user',
        content: content,
      );

      if (!ref.mounted) return;

      state = ChatState(
        messages: [...state.messages, userMessage],
        isSending: true,
      );

      // 2. Transmettre les 20 derniers messages à FastAPI (contexte)
      final history = state.messages;
      final recentHistory = history.length > 20
          ? history.sublist(history.length - 20)
          : history;

      final payload =
          recentHistory.map((message) => message.toChatJson()).toList();

      if (documentMode && payload.isNotEmpty) {
        final last = payload.last;
        payload[payload.length - 1] = {
          'role': last['role']!,
          'content': '@emsi ${last['content']}',
        };
      }

      final answer = await api.sendMessage(payload);

      if (!ref.mounted) return;

      // 3. Enregistrer la réponse complète dans Supabase
      final assistantMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'assistant',
        content: answer,
      );

      if (!ref.mounted) return;

      state = ChatState(
        messages: [...state.messages, assistantMessage],
      );
    } catch (e) {
      if (!ref.mounted) return;

      final String message;
      if (e is ApiException) {
        message = e.message;
      } else if (e is PostgrestException) {
        message = 'Erreur Supabase : ${e.message}';
      } else {
        message = 'Impossible de terminer la requête.';
      }

      state = ChatState(
        messages: state.messages,
        error: message,
      );
    }
  }
}

/// Un état distinct par conversation (family) ; libéré quand plus observé.
final chatViewModelProvider =
    NotifierProvider.autoDispose.family<ChatViewModel, ChatState, String>(
  ChatViewModel.new,
);
