import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'banner_rule.dart';
import 'screen_tracker.dart';

/// Mostra o aviso curto por cima de qualquer tela (020 FR-007): 4 s, tocável, só a mais recente
/// com "+N". Espera o fim da animação em tela inteira; não aparece na Home nem na tela do
/// mesmo assunto.
class NotificationBannerHost extends StatefulWidget {
  const NotificationBannerHost({
    super.key,
    required this.notifications,
    required this.onOpen,
    required this.child,
    this.tracker,
  });

  final Stream<List<AppNotification>> notifications;
  final void Function(AppNotification n) onOpen;
  final ScreenTracker? tracker;
  final Widget child;

  @override
  State<NotificationBannerHost> createState() => _NotificationBannerHostState();
}

class _NotificationBannerHostState extends State<NotificationBannerHost> {
  StreamSubscription<List<AppNotification>>? _sub;
  final List<AppNotification> _held = [];
  ({AppNotification n, int extra})? _showing;
  Timer? _timer;

  ScreenTracker get _tracker => widget.tracker ?? ScreenTracker.instance;

  @override
  void initState() {
    super.initState();
    _sub = widget.notifications.listen(_onFresh);
    _tracker.changes.addListener(_release);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    _tracker.changes.removeListener(_release);
    super.dispose();
  }

  void _onFresh(List<AppNotification> news) {
    final current = _tracker.current;
    final keep = <AppNotification>[];
    for (final n in news) {
      switch (bannerDecision(current, n)) {
        case BannerDecision.show:
          keep.add(n);
        case BannerDecision.hold:
          _held.add(n);
        case BannerDecision.drop:
          break;
      }
    }
    if (keep.isNotEmpty) _show(keep);
  }

  /// A tela mudou: o que esperava a animação sai (de novo pela regra, na tela nova).
  void _release() {
    if (_held.isEmpty || _tracker.current.kind == ScreenKind.fullScreenAnimation) return;
    final held = List.of(_held);
    _held.clear();
    _onFresh(held);
  }

  void _show(List<AppNotification> news) {
    _timer?.cancel();
    // Já havia um aviso na tela: ele entra no "+N" do novo.
    final carried = _showing == null ? 0 : _showing!.extra + 1;
    setState(() => _showing = (n: news.first, extra: news.length - 1 + carried));
    AppSounds.instance.cue('notification_in'); // 012: duas notas de colher, baixinhas
    _timer = Timer(NotificationBannerViewModel.duration, _hide);
  }

  void _hide() {
    _timer?.cancel();
    if (mounted) setState(() => _showing = null);
  }

  @override
  Widget build(BuildContext context) {
    final s = _showing;
    return Stack(
      children: [
        widget.child,
        if (s != null)
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: NotificationBannerComponent(
                  viewModel: NotificationBannerFactory.make(
                    type: s.n.type,
                    title: s.n.title,
                    body: s.n.body,
                    extraCount: s.extra,
                    onTap: () {
                      _hide();
                      widget.onOpen(s.n);
                    },
                    onDismiss: _hide,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
