import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/error_messages.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/responsive/window_size.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../../../shared/widgets/app_top_bar.dart';
import '../../chatbot_providers.dart';
import '../viewmodels/chat_view_model.dart';
import '../widgets/chat_bubbles.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    this.conversationId,
    this.initialMessage,
    this.intent,
  });

  final String? conversationId;
  final String? initialMessage;
  final String? intent;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _hasText = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final params = ChatRequestParams(
      conversationId: widget.conversationId,
      initialMessage: widget.initialMessage,
      intent: widget.intent,
    );
    final provider = ref.watch(chatProvider(params));
    final async = ref.watch(provider);
    final vm = ref.read(provider.notifier);

    ref.listen(provider, (_, next) {
      if (!next.hasValue) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      });
    });

    return Scaffold(
      appBar: AppTopBar(title: context.l10n.chatTitle),
      body: SafeArea(
        top: false,
        child: MaxWidthBox(
          child: switch (async) {
            AsyncData(:final value) => Column(
              children: [
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.lg,
                      AppSpacing.screen,
                      AppSpacing.lg,
                    ),
                    children: [
                      for (final message in value.messages) ...[
                        ChatMessageBubble(message: message),
                        if (!value.isLoading &&
                            value.errorCode == null &&
                            message == value.latestAssistant &&
                            message.suggestedReplies.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.sm),
                          SuggestedReplyChips(
                            replies: message.suggestedReplies,
                            onReply: (reply) async {
                              FocusScope.of(context).unfocus();
                              final error = await vm.sendMessage(
                                reply.label,
                                itineraryId: value.lastItineraryId,
                              );
                              if (!context.mounted) return;
                              if (error != null) _showError(context, error);
                            },
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (value.outgoing case final message?) ...[
                        ChatMessageBubble(message: message),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (value.isLoading) ...[
                        const ChatLoadingBubble(),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (value.errorCode case final code?) ...[
                        _ChatError(
                          message: context.l10n.errorFor(code),
                          onRetry: vm.retry,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
                ),
                _Composer(
                  controller: _controller,
                  hasText: _hasText,
                  isLoading: value.isLoading,
                  onChanged: (text) =>
                      setState(() => _hasText = text.trim().isNotEmpty),
                  onSend: () => _send(context, vm),
                ),
              ],
            ),
            AsyncError(:final error) => Padding(
              padding: AppSpacing.screenPadding,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.errorFor(
                        error is Failure ? error.code : ErrorCodes.unknown,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () => ref.invalidate(provider),
                      child: Text(context.l10n.retry),
                    ),
                  ],
                ),
              ),
            ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }

  Future<void> _send(BuildContext context, ChatViewModel vm) async {
    final message = _controller.text.trim();
    if (message.isEmpty || !vm.canSend) return;
    _controller.clear();
    setState(() => _hasText = false);
    FocusScope.of(context).unfocus();
    final error = await vm.sendMessage(message);
    if (context.mounted && error != null) _showError(context, error);
  }

  void _showError(BuildContext context, String code) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.errorFor(code))));
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.hasText,
    required this.isLoading,
    required this.onChanged,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool hasText;
  final bool isLoading;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.md,
      AppSpacing.md,
    ),
    decoration: BoxDecoration(
      color: context.colors.surface,
      border: Border(top: BorderSide(color: context.palette.border)),
    ),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.send,
            onSubmitted: isLoading ? null : (_) => onSend(),
            decoration: InputDecoration(
              hintText: context.l10n.chatHint,
              prefixIcon: IconButton(
                tooltip: context.l10n.chatSend,
                onPressed: hasText && !isLoading ? onSend : null,
                icon: Icon(
                  LucideIcons.send,
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ChatError extends StatelessWidget {
  const _ChatError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colors.errorContainer,
      borderRadius: AppRadii.lgAll,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.onErrorContainer,
            ),
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
      ],
    ),
  );
}
