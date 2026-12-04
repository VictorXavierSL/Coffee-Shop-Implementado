import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../app/admin_scene.dart';
import '../../app/inter_screens/inter_screen_controller.dart';
import '../../app/inter_screens/inter_screen_priority.dart';
import '../../app/inter_screens/inter_screen_texts.dart';
import '../../app/safe_change_notifier.dart';
import 'admin_promotions_coordinator.dart';
import 'admin_promotions_server.dart';

/// Promoções (025 US2, cenário 3): título, selo, regra, período e o cupom ligado. A primeira em
/// destaque vira o banner da Home (022). Atalho para os cupons.
class AdminPromotionsViewModel extends ChangeNotifier with SafeChangeNotifier, InterScreenController, AdminErrorHandling {
  AdminPromotionsViewModel({required AdminPromotionsServer server, required AdminPromotionsCoordinator coordinator})
      : _server = server,
        _coordinator = coordinator;

  final AdminPromotionsServer _server;
  final AdminPromotionsCoordinator _coordinator;

  @override
  AdminSceneCoordinator get adminCoordinator => _coordinator;

  List<AdminPromotion> _promotions = const [];
  List<AdminCoupon> _coupons = const [];
  List<AdminPromotion> get promotions => _promotions;

  Future<void> load() async {
    final error = await runBlocking(InterScreenTexts.adminPromotions, _server.load, ((List<AdminPromotion>, List<AdminCoupon>) r) {
      _promotions = r.$1;
      _coupons = r.$2;
      notifyListeners();
    });
    if (error != null) handleAdminError(error);
  }

  String? _codeOf(String? couponId) => _coupons.where((c) => c.id == couponId).firstOrNull?.code;

  /// [promotion] nula = nova. Datas em dd/mm/aaaa; o cupom pelo código (vazio = sem cupom).
  Future<void> edit(AdminPromotion? promotion) async {
    final values = await _coordinator.editFields(
      title: promotion == null ? 'Nova promoção' : 'Editar promoção',
      fields: [
        AdminField(key: 'title', label: 'Título', initial: promotion?.title ?? '', maxLength: 60),
        AdminField(key: 'tag', label: 'Selo', initial: promotion?.tag ?? 'Promo', maxLength: 20),
        AdminField(key: 'rule', label: 'Regra', initial: promotion?.rule ?? '', maxLength: 200),
        AdminField(
            key: 'startsAt',
            label: 'Início (dd/mm/aaaa)',
            initial: promotion?.startsAt == null ? '' : AdminInput.dateText(promotion!.startsAt!)),
        AdminField(
            key: 'endsAt', label: 'Fim (dd/mm/aaaa)', initial: promotion?.endsAt == null ? '' : AdminInput.dateText(promotion!.endsAt!)),
        AdminField(key: 'coupon', label: 'Código do cupom (opcional)', initial: _codeOf(promotion?.couponId) ?? ''),
      ],
    );
    if (values == null) return;
    final body = bodyFrom(values);
    if (body == null) return;
    try {
      await _server.save(body, id: promotion?.id);
      _coordinator.showMessage(AppMessageFactory.success('Promoção salva.'));
      await load();
    } on ApiException catch (e) {
      handleAdminError(e);
    }
  }

  /// Monta o corpo; `null` (com o aviso) quando uma data ou o código não confere.
  Json? bodyFrom(Map<String, String> v) {
    DateTime? day(String key, {bool end = false}) {
      final text = v[key]!.trim();
      if (text.isEmpty) return null;
      final d = AdminInput.date(text);
      return d == null ? null : (end ? d.add(const Duration(hours: 23, minutes: 59, seconds: 59)) : d);
    }

    final starts = day('startsAt');
    final ends = day('endsAt', end: true);
    if ((v['startsAt']!.trim().isNotEmpty && starts == null) || (v['endsAt']!.trim().isNotEmpty && ends == null)) {
      _coordinator.showMessage(AppMessageFactory.error('Use datas no formato dd/mm/aaaa.'));
      return null;
    }
    final code = v['coupon']!.trim().toUpperCase();
    final coupon = code.isEmpty ? null : _coupons.where((c) => c.code == code).firstOrNull;
    if (code.isNotEmpty && coupon == null) {
      _coordinator.showMessage(AppMessageFactory.error('Nenhum cupom com o código $code.'));
      return null;
    }
    return {
      'title': v['title']!.trim(),
      'tag': v['tag']!.trim().isEmpty ? 'Promo' : v['tag']!.trim(),
      'rule': v['rule']!.trim(),
      'startsAt': starts?.toUtc().toIso8601String(),
      'endsAt': ends?.toUtc().toIso8601String(),
      'couponId': coupon?.id,
    };
  }

  @override
  void onInterScreenAction(InterScreenAction action) => handleAdminInterScreenAction(action);

  TopBarViewModel get topBar => TopBarFactory.back(title: 'Promoções', onBack: _coordinator.close);

  ActionButtonViewModel get newButton => ActionButtonFactory.primary(label: 'Nova promoção', onPressed: () => edit(null));

  ShortcutRowViewModel get couponsRow => ShortcutRowFactory.make(
      icon: Icons.confirmation_number_outlined, label: 'Cupons', trailing: '${_coupons.length}', onTap: _coordinator.openCoupons);

  String _period(AdminPromotion p) {
    if (p.startsAt == null && p.endsAt == null) return 'Sem prazo';
    final from = p.startsAt == null ? '' : 'de ${AdminInput.dateText(p.startsAt!)} ';
    final to = p.endsAt == null ? '' : 'até ${AdminInput.dateText(p.endsAt!)}';
    return '$from$to'.trim();
  }

  List<ShortcutRowViewModel> get rows => [
        for (final (i, p) in _promotions.indexed)
          ShortcutRowFactory.make(
            icon: i == 0 ? Icons.star_rounded : Icons.local_offer_outlined,
            label: '${p.title} · ${p.tag}',
            trailing: [_period(p), if (_codeOf(p.couponId) case final code?) code].join(' · '),
            onTap: () => edit(p),
          ),
      ];

  String get bannerHint => 'A primeira da lista (estrela) aparece no banner da Home.';
}
