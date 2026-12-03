import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../foundations/app_spacing.dart';
import '../../foundations/app_theme.dart';
import '../../foundations/app_typography.dart';
import 'code_input_view_model.dart';

/// Seis casas desenhadas sobre um único campo de texto (aceita colar o código inteiro).
class CodeInputComponent extends StatefulWidget {
  const CodeInputComponent({super.key, required this.viewModel});

  final CodeInputViewModel viewModel;

  @override
  State<CodeInputComponent> createState() => _CodeInputComponentState();
}

class _CodeInputComponentState extends State<CodeInputComponent> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vm = widget.viewModel;
    final text = _controller.text;
    final error = vm.errorText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            Row(
              children: [
                for (var i = 0; i < vm.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: AnimatedContainer(
                      duration: AppDurations.fast,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          width: _focus.hasFocus && i == text.length.clamp(0, vm.length - 1) ? 2 : 1,
                          color: error != null
                              ? c.danger
                              : (_focus.hasFocus && i == text.length.clamp(0, vm.length - 1) ? c.primary : c.border),
                        ),
                      ),
                      child: Text(i < text.length ? text[i] : '', style: AppTypography.headline.copyWith(color: c.textPrimary)),
                    ),
                  ),
                ],
              ],
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: vm.autofocus,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(vm.length)],
                  onChanged: vm.onChanged,
                  decoration: InputDecoration(semanticCounterText: '', labelText: vm.semanticLabel),
                  showCursor: false,
                ),
              ),
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(error, style: AppTypography.caption.copyWith(color: c.danger)),
        ],
      ],
    );
  }
}
