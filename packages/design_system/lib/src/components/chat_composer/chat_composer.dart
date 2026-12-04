import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';

/// Campo do chat (029): contador N/250, botão de enviar e o aviso quando a conversa não aceita
/// mensagem (antes de sair ou encerrada).
@immutable
class ChatComposerViewModel {
  const ChatComposerViewModel({required this.onSend, this.maxLength = 250, this.disabledText});
  final void Function(String text) onSend;
  final int maxLength;

  /// Com texto, o campo some e o aviso aparece ("Conversa encerrada").
  final String? disabledText;
}

abstract final class ChatComposerFactory {
  static ChatComposerViewModel make({required void Function(String text) onSend, int maxLength = 250, String? disabledText}) =>
      ChatComposerViewModel(onSend: onSend, maxLength: maxLength, disabledText: disabledText);

  /// Contador como o cliente vê ("12/250").
  static String counter(String text, int max) => '${text.runes.length}/$max';
}

class ChatComposerComponent extends StatefulWidget {
  const ChatComposerComponent({super.key, required this.viewModel});
  final ChatComposerViewModel viewModel;

  @override
  State<ChatComposerComponent> createState() => _ChatComposerComponentState();
}

class _ChatComposerComponentState extends State<ChatComposerComponent> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty || text.runes.length > widget.viewModel.maxLength) return;
    widget.viewModel.onSend(text);
    _controller.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = widget.viewModel;
    if (vm.disabledText != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Text(vm.disabledText!, textAlign: TextAlign.center, style: AppTypography.body.copyWith(color: c.textSecondary)),
      );
    }
    final length = _controller.text.runes.length;
    final over = length > vm.maxLength;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Escreva uma mensagem',
                counterText: ChatComposerFactory.counter(_controller.text, vm.maxLength),
                counterStyle: AppTypography.caption.copyWith(color: over ? c.danger : c.textSecondary),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: IconButton.filled(
              onPressed: length == 0 || over ? null : _send,
              tooltip: 'Enviar',
              icon: const Icon(Icons.send_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
