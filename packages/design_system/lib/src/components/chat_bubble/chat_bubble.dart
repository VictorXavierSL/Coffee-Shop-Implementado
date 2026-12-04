import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Situação da minha mensagem: enviada, "Enviando…" ou "Não enviada" com "Tentar de novo".
enum ChatBubbleStatus { sent, sending, failed }

/// Uma mensagem do chat da entrega (029). O texto é sempre texto puro: nada vira link.
@immutable
class ChatBubbleViewModel {
  const ChatBubbleViewModel({
    required this.body,
    required this.time,
    required this.mine,
    this.authorName,
    this.status = ChatBubbleStatus.sent,
    this.onRetry,
  });
  final String body;

  /// "14:32".
  final String time;
  final bool mine;

  /// Nome de quem escreveu (só nas mensagens do outro lado e na leitura do ADM).
  final String? authorName;
  final ChatBubbleStatus status;
  final VoidCallback? onRetry;
}

abstract final class ChatBubbleFactory {
  static ChatBubbleViewModel make({
    required String body,
    required String time,
    required bool mine,
    String? authorName,
    ChatBubbleStatus status = ChatBubbleStatus.sent,
    VoidCallback? onRetry,
  }) =>
      ChatBubbleViewModel(body: body, time: time, mine: mine, authorName: authorName, status: status, onRetry: onRetry);
}

class ChatBubbleComponent extends StatelessWidget {
  const ChatBubbleComponent({super.key, required this.viewModel});
  final ChatBubbleViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = viewModel;
    final background = vm.mine ? c.primary : c.surfaceVariant;
    final foreground = vm.mine ? c.onPrimary : c.textPrimary;
    final meta = switch (vm.status) {
      ChatBubbleStatus.sending => 'Enviando…',
      ChatBubbleStatus.failed => 'Não enviada',
      ChatBubbleStatus.sent => vm.time,
    };
    return Align(
      alignment: vm.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
          child: Column(
            crossAxisAlignment: vm.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (vm.authorName != null)
                Text(vm.authorName!, style: AppTypography.captionStrong.copyWith(color: c.textSecondary)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: vm.status == ChatBubbleStatus.failed ? c.danger.withValues(alpha: 0.14) : background,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Text(vm.body,
                    style: AppTypography.body.copyWith(color: vm.status == ChatBubbleStatus.failed ? c.textPrimary : foreground)),
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(meta,
                      style: AppTypography.caption
                          .copyWith(color: vm.status == ChatBubbleStatus.failed ? c.danger : c.textSecondary)),
                  if (vm.status == ChatBubbleStatus.failed && vm.onRetry != null)
                    TextButton(onPressed: vm.onRetry, child: const Text('Tentar de novo')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
