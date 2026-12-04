import 'package:flutter/material.dart';

import '../../sound/app_sounds.dart';
import '../../sound/sound_zone.dart';
import '../../foundations/app_spacing.dart';

/// Respostas rápidas do entregador (029): um toque envia o texto.
@immutable
class QuickRepliesViewModel {
  const QuickRepliesViewModel({required this.replies, required this.onSelected});
  final List<String> replies;
  final void Function(String reply) onSelected;
}

abstract final class QuickRepliesFactory {
  static QuickRepliesViewModel make({required List<String> replies, required void Function(String reply) onSelected}) =>
      QuickRepliesViewModel(replies: replies, onSelected: onSelected);
}

class QuickRepliesComponent extends StatelessWidget {
  const QuickRepliesComponent({super.key, required this.viewModel});
  final QuickRepliesViewModel viewModel;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Row(children: [
          for (final r in viewModel.replies)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: ActionChip(label: Text(r), onPressed: context.withTapSound(TapKind.selecao, () => viewModel.onSelected(r))),
            ),
        ]),
      );
}
