import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/extensions/context_x.dart';
import '../../chatbot_routes.dart';
import '../../domain/entities/chat.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatMessageRole.user;
    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isUser
            ? context.palette.brandSurface
            : context.palette.surfaceMuted,
        borderRadius: AppRadii.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Icon(LucideIcons.sparkles, size: 18, color: context.palette.link),
            const SizedBox(height: AppSpacing.xs),
          ],
          Text(
            message.text,
            textDirection: Bidi.detectRtlDirectionality(message.text)
                ? TextDirection.rtl
                : TextDirection.ltr,
            style: context.text.bodyMedium?.copyWith(
              color: isUser
                  ? context.palette.onBrandSurface
                  : context.palette.ink,
            ),
          ),
          for (final attachment in message.attachments)
            if (attachment.type == 'itinerary') ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  ChatbotRoutes.itinerary(attachment.itineraryId),
                ),
                icon: const Icon(LucideIcons.map),
                label: Text(context.l10n.chatViewPlan),
              ),
            ],
        ],
      ),
    );

    return Align(
      alignment: isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: bubble,
    );
  }
}

class ChatLoadingBubble extends StatelessWidget {
  const ChatLoadingBubble({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: AppRadii.lgAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.sparkles, size: 18, color: context.palette.link),
          const SizedBox(width: AppSpacing.xs),
          Text(context.l10n.chatThinking, style: context.text.bodyMedium),
        ],
      ),
    ),
  );
}

class SuggestedReplyChips extends StatelessWidget {
  const SuggestedReplyChips({
    super.key,
    required this.replies,
    required this.onReply,
  });

  final List<SuggestedReply> replies;
  final ValueChanged<SuggestedReply> onReply;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.xs,
    runSpacing: AppSpacing.xs,
    children: [
      for (final reply in replies)
        ActionChip(label: Text(reply.label), onPressed: () => onReply(reply)),
    ],
  );
}
