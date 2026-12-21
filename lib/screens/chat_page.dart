import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/conversation.dart';
import '../viewmodels/chat_viewmodel.dart';

class ChatPage extends ConsumerStatefulWidget {
  final Conversation conversation;

  const ChatPage({
    super.key,
    required this.conversation,
  });

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  // false = Généraliste, true = Assistant EMSI (RAG)
  bool _documentMode = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref
          .read(chatViewModelProvider(widget.conversation.id).notifier)
          .loadMessages();
    });
  }

  @override
  void dispose() {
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
      }
    });

    final chat = ref.watch(provider);
    final colors = Theme.of(context).colorScheme;

    final busy = chat.isLoading || chat.isSending;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.conversation.title),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (chat.isLoading) const LinearProgressIndicator(),

            // Défi 1 : sélecteur de mode
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Généraliste'),
                    icon: Icon(Icons.smart_toy_outlined),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Assistant EMSI'),
                    icon: Icon(Icons.school_outlined),
                  ),
                ],
                selected: {_documentMode},
                onSelectionChanged: busy
                    ? null
                    : (selection) {
                        setState(() => _documentMode = selection.first);
                      },
              ),
            ),

            Expanded(
              child: chat.messages.isEmpty
                  ? const Center(
                      child: Text('Posez votre première question'),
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
                              color: message.isUser
                                  ? colors.primaryContainer
                                  : colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: SelectableText(message.content),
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
                        hintText: _documentMode
                            ? 'Question sur l’EMSI...'
                            : 'Votre question...',
                        border: const OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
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

  void _send(bool busy, String? error) {
    if (busy || error != null) return;

    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();
    ref
        .read(chatViewModelProvider(widget.conversation.id).notifier)
        .sendMessage(text, documentMode: _documentMode);
  }
}
