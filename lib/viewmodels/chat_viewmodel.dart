import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_mode.dart';
import '../models/chat_reply.dart';
import '../models/message.dart';
import '../providers/chat_providers.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';

class ChatState {
  final List<Message> messages;
  final bool isLoading;
  final bool isSending;
  final String? error;

  /// TP9 : action proposée par l'assistant, en attente de confirmation.
  final PendingAction? pending;

  /// TP9 : réponses rapides (ex. créneaux alternatifs) du dernier message.
  final List<ChatSuggestion> suggestions;

  const ChatState({
    this.messages = const [],
    this.isLoading = false,
    this.isSending = false,
    this.error,
    this.pending,
    this.suggestions = const [],
  });

  ChatState copyWith({
    List<Message>? messages,
    bool? isLoading,
    bool? isSending,
    String? error,
    bool clearError = false,
    PendingAction? pending,
    bool clearPending = false,
    List<ChatSuggestion>? suggestions,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      error: clearError ? null : (error ?? this.error),
      pending: clearPending ? null : (pending ?? this.pending),
      suggestions: suggestions ?? this.suggestions,
    );
  }
}

class ChatViewModel extends Notifier<ChatState> {
  final String conversationId;

  ChatViewModel(this.conversationId);

  @override
  ChatState build() {
    return const ChatState();
  }

  String _errorMessage(Object e) {
    if (e is ApiException) return e.message;
    if (e is PostgrestException) return 'Erreur Supabase : ${e.message}';
    return 'Impossible de terminer la requête.';
  }

  Future<void> loadMessages() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final repository = ref.read(chatRepositoryProvider);
      final messages = await repository.getMessages(conversationId);

      if (!ref.mounted) return;

      state = ChatState(messages: messages);

      // TP9 : restaure les boutons Confirmer / Annuler si une proposition est
      // encore en attente (échec silencieux : ce n'est qu'un confort).
      try {
        final pending =
            await ref.read(apiServiceProvider).getPending(conversationId);
        if (!ref.mounted) return;
        state = state.copyWith(
          pending: pending,
          clearPending: pending == null,
        );
      } catch (_) {}
    } catch (e) {
      if (!ref.mounted) return;

      state = ChatState(
        messages: state.messages,
        error: 'Impossible de charger les messages.',
      );
    }
  }

  /// [mode] : général, EMSI (RAG), planning intelligent ou auto (unifié).
  /// Le mode est transmis au backend ; le message enregistré dans Supabase
  /// reste tel que l'utilisateur l'a saisi.
  Future<void> sendMessage(
    String content, {
    ChatMode mode = ChatMode.general,
  }) async {
    content = content.trim();

    if (content.isEmpty || state.isSending || state.isLoading) {
      return;
    }

    final repository = ref.read(chatRepositoryProvider);
    final api = ref.read(apiServiceProvider);

    state = state.copyWith(
      isSending: true,
      clearError: true,
      suggestions: const [],
    );

    try {
      // 1. Enregistrer la question dans Supabase
      final userMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'user',
        content: content,
      );

      if (!ref.mounted) return;

      state = state.copyWith(messages: [...state.messages, userMessage]);

      // 2. Transmettre les 20 derniers messages à FastAPI (contexte)
      final history = state.messages;
      final recentHistory = history.length > 20
          ? history.sublist(history.length - 20)
          : history;

      final payload =
          recentHistory.map((message) => message.toChatJson()).toList();

      double? latitude;
      double? longitude;
      final geoRequest = content.toLowerCase().contains('campus') ||
          content.toLowerCase().contains('où suis') ||
          content.toLowerCase().contains('distance') ||
          content.toLowerCase().contains('position');
      if (geoRequest) {
        try {
          final location = LocationService();
          if (await location.ensurePermission()) {
            final position = await location.getCurrentPosition();
            latitude = position.coordinates.latitude;
            longitude = position.coordinates.longitude;
          }
        } catch (_) {}
      }

      final reply = await api.sendMessage(
        payload,
        mode: mode,
        conversationId: conversationId,
        latitude: latitude,
        longitude: longitude,
      );

      if (!ref.mounted) return;

      // 3. Enregistrer la réponse complète dans Supabase
      final assistantMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'assistant',
        content: reply.answer,
      );

      if (!ref.mounted) return;

      state = state.copyWith(
        messages: [...state.messages, assistantMessage],
        isSending: false,
        pending: reply.pending,
        clearPending: reply.pending == null,
        suggestions: reply.suggestions,
      );
    } catch (e) {
      if (!ref.mounted) return;

      state = state.copyWith(isSending: false, error: _errorMessage(e));
    }
  }

  /// Boutons « Confirmer » / « Annuler » sous une proposition de l'assistant.
  /// Rien n'est modifié côté planning tant que l'étudiant n'a pas confirmé.
  Future<void> resolvePending({required bool confirm}) async {
    final pending = state.pending;
    if (pending == null || state.isSending || state.isLoading) return;

    final repository = ref.read(chatRepositoryProvider);
    final api = ref.read(apiServiceProvider);

    state = state.copyWith(
      isSending: true,
      clearError: true,
      suggestions: const [],
    );

    try {
      final userMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'user',
        content: confirm ? 'Oui, je confirme.' : 'Non, j’annule.',
      );

      if (!ref.mounted) return;
      state = state.copyWith(messages: [...state.messages, userMessage]);

      final answer = await api.resolvePending(pending.id, confirm: confirm);

      if (!ref.mounted) return;

      final assistantMessage = await repository.addMessage(
        conversationId: conversationId,
        role: 'assistant',
        content: answer,
      );

      if (!ref.mounted) return;

      state = state.copyWith(
        messages: [...state.messages, assistantMessage],
        isSending: false,
        clearPending: true,
      );
    } catch (e) {
      if (!ref.mounted) return;

      state = state.copyWith(isSending: false, error: _errorMessage(e));
    }
  }
}

/// Un état distinct par conversation (family) ; libéré quand plus observé.
final chatViewModelProvider =
    NotifierProvider.autoDispose.family<ChatViewModel, ChatState, String>(
  ChatViewModel.new,
);
