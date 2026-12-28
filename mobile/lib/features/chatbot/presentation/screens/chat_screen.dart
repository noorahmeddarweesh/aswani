import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show Bidi;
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
      if (next.value?.isLoading != true) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          0,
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
                    reverse: true,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.lg,
                      AppSpacing.screen,
                      AppSpacing.lg,
                    ),
                    children: <Widget>[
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
                              await vm.sendMessage(
                                reply.label,
                                itineraryId: value.lastItineraryId,
                              );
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
                          message: code == ErrorCodes.noConnection
                              ? context.l10n.chatInterrupted
                              : context.l10n.errorFor(code),
                          onRetry: vm.retry,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ].reversed.toList(),
                  ),
                ),
                _Composer(
                  controller: _controller,
                  isLoading: value.isLoading,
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
    FocusScope.of(context).unfocus();
    await vm.sendMessage(message);
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.isLoading,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.md,
      AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: context.colors.surface,
      border: Border(top: BorderSide(color: context.palette.border)),
    ),
    child: ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final enabled = !isLoading && value.text.trim().isNotEmpty;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
                textDirection: value.text.isEmpty
                    ? null
                    : Bidi.detectRtlDirectionality(value.text)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                minLines: 1,
                maxLines: 4,
                maxLength: 500,
                textInputAction: TextInputAction.send,
                onSubmitted: enabled ? (_) => onSend() : null,
                decoration: InputDecoration(
                  hintText: context.l10n.chatHint,
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filled(
              tooltip: context.l10n.chatSend,
              onPressed: enabled ? onSend : null,
              icon: const Icon(LucideIcons.send),
            ),
          ],
        );
      },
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
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: context.colors.onErrorContainer,
          ),
          onPressed: onRetry,
          child: Text(context.l10n.retry),
        ),
      ],
    ),
  );
}
