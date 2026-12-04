import 'package:flutter/material.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import '../action_button/action_button_component.dart';
import '../action_button/action_button_factory.dart';
import 'rating_form_view_model.dart';

/// Estrelas de entrada (toque; acessível como "N de 5 estrelas"), campo de comentário com
/// contador e botão. O comentário é texto puro; nada aqui interpreta marcação.
class RatingFormComponent extends StatefulWidget {
  const RatingFormComponent({super.key, required this.viewModel});

  final RatingFormViewModel viewModel;

  @override
  State<RatingFormComponent> createState() => _RatingFormComponentState();
}

class _RatingFormComponentState extends State<RatingFormComponent> {
  // Estado só visual: o controller do texto. O valor vive na ViewModel da cena.
  late final TextEditingController _controller = TextEditingController(text: widget.viewModel.comment);

  @override
  void didUpdateWidget(covariant RatingFormComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A cena trocou de item (outro café) ou corrigiu o texto: segue o valor dela.
    if (widget.viewModel.comment != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.viewModel.comment,
        selection: TextSelection.collapsed(offset: widget.viewModel.comment.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(vm.title, style: AppTypography.title.copyWith(color: c.textPrimary)),
        if (vm.subtitle != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(vm.subtitle!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
        ],
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              Semantics(
                button: true,
                selected: vm.rating == i,
                label: '$i de 5 estrelas',
                excludeSemantics: true,
                child: IconButton(
                  key: ValueKey('rating_star_$i'),
                  onPressed: vm.isSaving || vm.onRatingChanged == null ? null : () => vm.onRatingChanged!(i),
                  iconSize: 36,
                  icon: Icon(i <= vm.rating ? Icons.star_rounded : Icons.star_border_rounded, color: c.star),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const ValueKey('rating_comment'),
          controller: _controller,
          enabled: !vm.isSaving,
          minLines: 3,
          maxLines: 6,
          onChanged: vm.onCommentChanged,
          style: AppTypography.body.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            hintText: 'Conte como foi (opcional)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            vm.counterLabel,
            style: AppTypography.caption.copyWith(color: vm.overLimit ? c.danger : c.textSecondary),
          ),
        ),
        if (vm.errorText != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(vm.errorText!, style: AppTypography.caption.copyWith(color: c.danger)),
        ],
        const SizedBox(height: AppSpacing.md),
        ActionButtonComponent(
          viewModel: ActionButtonFactory.primary(
            label: vm.submitLabel,
            isLoading: vm.isSaving,
            isEnabled: vm.canSubmit,
            onPressed: vm.onSubmit,
          ),
        ),
      ],
    );
  }
}
