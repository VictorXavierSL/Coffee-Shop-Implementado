import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/inter_screens/inter_screen_host.dart';
import 'legal_document_view_model.dart';

class LegalDocumentView extends StatefulWidget {
  const LegalDocumentView({super.key, required this.viewModel});
  final LegalDocumentViewModel viewModel;

  @override
  State<LegalDocumentView> createState() => _LegalDocumentViewState();
}

class _LegalDocumentViewState extends State<LegalDocumentView> {
  LegalDocumentViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    vm.load();
  }

  @override
  void dispose() {
    vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InterScreenHost(
      controller: vm,
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: vm,
            builder: (context, _) {
              final doc = vm.document;
              return Column(
                children: [
                  TopBarComponent(viewModel: TopBarFactory.back(title: vm.title, onBack: vm.close)),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        if (vm.versionLabel != null)
                          Text(vm.versionLabel!, style: AppTypography.caption.copyWith(color: c.textSecondary)),
                        if (doc?.changesSummary != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: c.primaryContainer,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                            child: Text('O que mudou: ${doc!.changesSummary}',
                                style: AppTypography.caption.copyWith(color: c.onPrimaryContainer)),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        for (final b in vm.blocks)
                          switch (b.kind) {
                            LegalBlockKind.subtitle => Padding(
                                padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
                                child: SelectableText(b.text, style: AppTypography.titleSmall.copyWith(color: c.textPrimary)),
                              ),
                            LegalBlockKind.item => Padding(
                                padding: const EdgeInsets.only(left: AppSpacing.sm, bottom: AppSpacing.xs),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('•  ', style: AppTypography.body.copyWith(color: c.textBody, height: 1.7)),
                                  Expanded(
                                    child: SelectableText(b.text, style: AppTypography.body.copyWith(color: c.textBody, height: 1.7)),
                                  ),
                                ]),
                              ),
                            LegalBlockKind.paragraph => Padding(
                                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: SelectableText(b.text, style: AppTypography.body.copyWith(color: c.textBody, height: 1.7)),
                              ),
                          },
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
