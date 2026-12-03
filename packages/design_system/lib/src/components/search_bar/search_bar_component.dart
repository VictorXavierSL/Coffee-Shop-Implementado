import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'search_bar_view_model.dart';

/// Barra de busca (031). `StatefulWidget` só pelo controller e pelo foco (estado visual); o texto
/// é repassado à ViewModel da cena por `onChanged`.
class SearchBarComponent extends StatefulWidget {
  const SearchBarComponent({super.key, required this.viewModel, this.focusNode});

  final SearchBarViewModel viewModel;

  /// Foco controlado por fora (a transição foca o campo no fim da animação).
  final FocusNode? focusNode;

  @override
  State<SearchBarComponent> createState() => _SearchBarComponentState();
}

class _SearchBarComponentState extends State<SearchBarComponent> {
  late final TextEditingController _controller = TextEditingController(text: widget.viewModel.initialValue);

  SearchBarViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    _vm.onChanged?.call('');
    _vm.onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final decoration = BoxDecoration(color: c.heroSurface, borderRadius: BorderRadius.circular(AppRadius.md));

    if (_vm.isTrigger) {
      return Semantics(
        button: true,
        label: _vm.hint,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: _vm.onTap,
            child: Ink(
              height: 52,
              decoration: decoration,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 20, color: c.onHero),
                  const SizedBox(width: AppSpacing.sm),
                  Text(_vm.hint, style: AppTypography.body.copyWith(color: c.onHeroMuted)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 52,
      decoration: decoration,
      child: Row(
        children: [
          if (_vm.onBack != null)
            IconButton(
              onPressed: _vm.onBack,
              tooltip: 'Voltar',
              icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: c.onHero),
            )
          else
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md, right: AppSpacing.xs),
              child: Icon(Icons.search_rounded, size: 20, color: c.onHero),
            ),
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: widget.focusNode,
              autofocus: _vm.autofocus,
              textInputAction: TextInputAction.search,
              inputFormatters: [LengthLimitingTextInputFormatter(_vm.maxLength)],
              onChanged: _vm.onChanged,
              onSubmitted: _vm.onSubmitted,
              style: AppTypography.body.copyWith(color: c.onHero),
              cursorColor: c.onHero,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: _vm.hint,
                hintStyle: AppTypography.body.copyWith(color: c.onHeroMuted),
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            IconButton(
              onPressed: _clear,
              tooltip: 'Limpar busca',
              icon: Icon(Icons.close_rounded, size: 20, color: c.onHero),
            )
          else
            const SizedBox(width: AppSpacing.md),
        ],
      ),
    );
  }
}
