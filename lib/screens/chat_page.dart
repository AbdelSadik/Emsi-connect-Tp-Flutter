import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chat_mode.dart';
import '../models/conversation.dart';
import '../viewmodels/chat_viewmodel.dart';
import '../models/assistant_avatar_state.dart';
import '../services/voice_service.dart';
import '../widgets/assistant_avatar.dart';

class ChatPage extends ConsumerStatefulWidget {
  final Conversation conversation;

  const ChatPage({super.key, required this.conversation});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _voice = VoiceService();
  AssistantAvatarState _avatarState = AssistantAvatarState.idle;
  int _lastSpokenMessageCount = 0;

  // Généraliste, Assistant EMSI (RAG), Planning intelligent (TP9) ou Auto (bonus)
  ChatMode _mode = ChatMode.general;

  @override
  void initState() {
    super.initState();
    _voice.loadPreferences();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref
          .read(chatViewModelProvider(widget.conversation.id).notifier)
          .loadMessages();
    });
  }

  @override
  void dispose() {
    _voice.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = chatViewModelProvider(widget.conversation.id);

    // Fait défiler la liste vers le dernier message quand il y en a un nouveau.
    ref.listen(provider, (previous, next) {
      if (previous?.messages.length != next.messages.length) {
        _scrollToBottom();
        if (next.messages.isNotEmpty &&
            !next.messages.last.isUser &&
            next.messages.length > _lastSpokenMessageCount) {
          _lastSpokenMessageCount = next.messages.length;
          _speakResponse(next.messages.last.content);
        }
      }
    });

    final chat = ref.watch(provider);
    final colors = Theme.of(context).colorScheme;

    final busy = chat.isLoading || chat.isSending;

    return Scaffold(
      appBar: AppBar(title: Text(widget.conversation.title)),
      body: SafeArea(
        child: Column(
          children: [
            if (chat.isLoading) const LinearProgressIndicator(),
            Card(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AssistantAvatar(state: _avatarState, size: 72),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Reponses vocales'),
                          value: _voice.voiceEnabled,
                          onChanged: (enabled) async {
                            await _voice.setVoiceEnabled(enabled);
                            if (mounted) setState(() {});
                          },
                        ),
                        SizedBox(
                          width: 180,
                          child: Slider(
                            value: _voice.speechRate,
                            min: 0.25,
                            max: 0.8,
                            divisions: 11,
                            label: '${(_voice.speechRate * 100).round()}%',
                            onChanged: (rate) async {
                              await _voice.setSpeechRate(rate);
                              if (mounted) setState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Sélecteur de mode (TP7 / TP8 / TP9 / bonus)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  for (final mode in ChatMode.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(_modeIcon(mode), size: 18),
                        label: Text(mode.label),
                        selected: _mode == mode,
                        onSelected: chat.isSending
                            ? null
                            : (_) => setState(() => _mode = mode),
                      ),
                    ),
                ],
              ),
            ),

            Expanded(
              child: chat.messages.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, size: 40, color: AppTheme.seedColor),
                          Text('Posez votre première question'),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: chat.messages.length,
                      itemBuilder: (context, index) {
                        final message = chat.messages[index];

                        return Align(
                          alignment: message.isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 320),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: message.isUser ? AppTheme.gradient : null,
                              color: message.isUser ? null : colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(22),
                                topRight: const Radius.circular(22),
                                bottomLeft: Radius.circular(message.isUser ? 22 : 4),
                                bottomRight: Radius.circular(message.isUser ? 4 : 22),
                              ),
                            ),
                            child: SelectableText(
                              message.content,
                              style: TextStyle(color: message.isUser ? Colors.white : colors.onSurface),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            if (chat.isSending)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('L’assistant prépare sa réponse...'),
              ),

            // TP9 : proposition en attente -> confirmation explicite (BF4)
            if (chat.pending != null && !chat.isSending && chat.error == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Card(
                  color: colors.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Icon(Icons.pending_actions),
                        ),
                        const Expanded(
                          child: Text(
                            'Action en attente de votre confirmation',
                          ),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => ref
                                    .read(provider.notifier)
                                    .resolvePending(confirm: false),
                          child: const Text('Annuler'),
                        ),
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () => ref
                                    .read(provider.notifier)
                                    .resolvePending(confirm: true),
                          child: const Text('Confirmer'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // TP9 : créneaux alternatifs / choix proposés par l'assistant (BF5)
            if (chat.suggestions.isNotEmpty && !chat.isSending)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final s in chat.suggestions)
                        ActionChip(
                          avatar: const Icon(Icons.schedule, size: 16),
                          label: Text(s.label),
                          onPressed: busy
                              ? null
                              : () => ref
                                    .read(provider.notifier)
                                    .sendMessage(s.message, mode: _mode),
                        ),
                    ],
                  ),
                ),
              ),

            if (chat.error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    Text(
                      chat.error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.error),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              ref.read(provider.notifier).loadMessages();
                            },
                      child: const Text('Actualiser'),
                    ),
                  ],
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !busy,
                      maxLength: 2000,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(busy, chat.error),
                      decoration: InputDecoration(
                        hintText: _mode.hint,
                        border: const OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _voice.isListening
                        ? 'Arreter l\'ecoute'
                        : 'Poser une question a la voix',
                    icon: Icon(
                      _voice.isListening ? Icons.stop_circle : Icons.mic,
                      color: _voice.isListening ? Colors.red : null,
                    ),
                    onPressed: busy
                        ? null
                        : () => _voice.isListening
                              ? _stopListening()
                              : _startListening(),
                  ),
                  if (_voice.isSpeaking)
                    IconButton(
                      tooltip: 'Interrompre la reponse',
                      icon: const Icon(Icons.stop),
                      onPressed: () async {
                        await _voice.stopSpeaking();
                        if (mounted) {
                          setState(
                            () =>
                                _avatarState = AssistantAvatarState.interrupted,
                          );
                        }
                      },
                    ),
                  IconButton(
                    tooltip: 'Reecouter la derniere reponse',
                    icon: const Icon(Icons.volume_up),
                    onPressed:
                        chat.messages
                            .where((message) => !message.isUser)
                            .isEmpty
                        ? null
                        : () {
                            final answer = chat.messages
                                .where((message) => !message.isUser)
                                .last
                                .content;
                            _speakResponse(answer);
                          },
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: busy || chat.error != null
                        ? null
                        : () => _send(busy, chat.error),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _modeIcon(ChatMode mode) {
    switch (mode) {
      case ChatMode.general:
        return Icons.smart_toy_outlined;
      case ChatMode.emsi:
        return Icons.school_outlined;
      case ChatMode.planning:
        return Icons.calendar_month;
      case ChatMode.auto:
        return Icons.auto_awesome;
    }
  }

  void _send(bool busy, String? error) {
    if (busy || error != null) return;

    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() => _avatarState = AssistantAvatarState.thinking);
    _controller.clear();
    ref
        .read(chatViewModelProvider(widget.conversation.id).notifier)
        .sendMessage(text, mode: _mode);
  }

  Future<void> _startListening() async {
    setState(() {
      _avatarState = AssistantAvatarState.listening;
    });
    final started = await _voice.startListening(
      onResult: (text) {
        if (!mounted) return;
        setState(() {
          _controller.text = text;
          _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: text.length),
          );
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _avatarState = AssistantAvatarState.idle);
      },
    );
    if (!started && mounted) {
      setState(() => _avatarState = AssistantAvatarState.error);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone indisponible ou permission refusee.'),
        ),
      );
    }
  }

  Future<void> _stopListening() async {
    await _voice.stopListening();
    if (!mounted) return;
    setState(() => _avatarState = AssistantAvatarState.idle);
  }

  Future<void> _speakResponse(String response) async {
    if (!_voice.voiceEnabled) {
      if (mounted) setState(() => _avatarState = AssistantAvatarState.idle);
      return;
    }
    final text = response
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'[\u0000-\u001F]'), ' ')
        .trim();
    await _voice.speak(
      text,
      onStart: () {
        if (mounted) {
          setState(() => _avatarState = AssistantAvatarState.speaking);
        }
      },
      onComplete: () {
        if (mounted) setState(() => _avatarState = AssistantAvatarState.idle);
      },
      onCancel: () {
        if (mounted) {
          setState(() => _avatarState = AssistantAvatarState.interrupted);
        }
      },
    );
  }
}
