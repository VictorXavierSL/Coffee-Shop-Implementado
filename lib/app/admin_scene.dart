import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'app_navigator.dart';
import 'inter_screens/error_catalog.dart';
import 'inter_screens/inter_screen_priority.dart';
import 'session_expired.dart';

/// Papéis comuns aos Coordinators das telas de operação do ADM (025).
abstract interface class AdminSceneCoordinator {
  void close();
  void showMessage(AppMessageViewModel message);
  void accessDenied();
  void sessionExpired();

  /// Pede a senha do ADM de novo (024 A-1, 025 FR-009). `null` = cancelou.
  Future<String?> askPassword();

  /// Pergunta de sim ou não.
  Future<bool> confirm({required String title, required String message, required String confirmLabel});

  /// Janela de edição com campos de texto. `null` = cancelou; senão, valor de cada [AdminField.key].
  Future<Map<String, String>?> editFields({required String title, required List<AdminField> fields, String saveLabel});
}

/// Implementação padrão, pelo [AppNavigator].
mixin DefaultAdminSceneCoordinator implements AdminSceneCoordinator {
  @override
  void close() => AppNavigator.pop<void>();

  @override
  void showMessage(AppMessageViewModel message) => AppNavigator.showAppMessage(message);

  @override
  void accessDenied() => goToLoginAfterAccessDenied();

  @override
  void sessionExpired() => goToLoginAfterSessionExpired();

  @override
  Future<String?> askPassword() => AdminDialogs.askPassword();

  @override
  Future<bool> confirm({required String title, required String message, required String confirmLabel}) =>
      AppNavigator.confirm(title: title, message: message, confirmLabel: confirmLabel);

  @override
  Future<Map<String, String>?> editFields({required String title, required List<AdminField> fields, String saveLabel = 'Salvar'}) =>
      AdminDialogs.editFields(title: title, fields: fields, saveLabel: saveLabel);
}

/// Erros das telas de ADM: acesso negado volta ao login, sessão vencida também; o resto vira
/// aviso curto, com os campos recusados quando o servidor os aponta.
mixin AdminErrorHandling {
  AdminSceneCoordinator get adminCoordinator;

  /// Mensagem de um erro de API para o ADM (campos do `validation_error` em português).
  static String messageFor(ApiException e) {
    if (e.code == 'validation_error') {
      final fields = [
        for (final f in (e.details?['fields'] as List? ?? const []))
          if (f is Map && f['field'] is String) AdminFieldNames.label(f['field'] as String, f['rule'] as String?),
      ];
      return fields.isEmpty ? 'Confira os dados.' : 'Confira: ${fields.toSet().join(', ')}.';
    }
    if (e.statusCode == 409 || e.statusCode == 403 || e.statusCode == 413 || e.statusCode == 415) return e.message;
    return ErrorCatalog.resolve(e).title;
  }

  /// `true` quando o erro já levou a pessoa para outra tela (acesso negado ou sessão vencida).
  bool leaveOnAdminError(ApiException e) {
    if (e.code == 'forbidden') {
      adminCoordinator.accessDenied();
      return true;
    }
    if (e.statusCode == 401) {
      adminCoordinator.sessionExpired();
      return true;
    }
    return false;
  }

  void handleAdminError(ApiException e) {
    if (leaveOnAdminError(e)) return;
    adminCoordinator.showMessage(AppMessageFactory.error(messageFor(e)));
  }

  /// Ações das inter telas em tela inteira.
  void handleAdminInterScreenAction(InterScreenAction action) {
    switch (action) {
      case InterScreenAction.goLogin:
        adminCoordinator.sessionExpired();
      case InterScreenAction.goHome || InterScreenAction.goMenu:
        adminCoordinator.close();
      case _:
        break;
    }
  }
}

/// Nomes dos campos do servidor, para o aviso "Confira: ...".
abstract final class AdminFieldNames {
  static String label(String field, String? rule) {
    final base = field.split('.').first.replaceAll(RegExp(r'\[\d+\]'), '');
    final name = switch (base) {
      'name' => 'nome',
      'subtitle' => 'subtítulo',
      'description' => 'descrição',
      'categoryId' => 'categoria',
      'sizes' => 'tamanhos',
      'price' => 'preço',
      'cost' => 'custo',
      'maxQuantity' => 'limite',
      'status' => 'situação',
      'code' => 'código',
      'kind' => 'tipo do desconto',
      'value' => 'valor do desconto',
      'minProductsTotal' => 'valor mínimo',
      'startsAt' => 'início',
      'endsAt' => 'fim',
      'rule' => 'regra',
      'title' => 'título',
      'tag' => 'selo',
      'couponId' => 'cupom',
      'deliveryBase' => 'entrega até a distância base',
      'deliveryBaseKm' => 'distância base',
      'deliveryPerKm' => 'valor por km',
      'deliveryMax' => rule == 'below_base' ? 'teto (não pode ser menor que a base)' : 'teto da entrega',
      'cancellationPercent' => 'taxa de cancelamento',
      'note' => 'nota',
      'decision' => 'decisão',
      'compatibility' || 'categories' || 'products' => 'compatibilidade',
      _ => base,
    };
    return name;
  }
}

/// Um campo da janela de edição.
@immutable
class AdminField {
  const AdminField({required this.key, required this.label, this.initial = '', this.money = false, this.maxLength, this.hint});
  final String key;
  final String label;
  final String initial;
  final bool money;
  final int? maxLength;
  final String? hint;
}

/// Janelas simples do Painel de ADM.
abstract final class AdminDialogs {
  static Future<String?> askPassword() async {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return null;
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirme sua senha'),
        content: AppTextFieldComponent(
          viewModel: AppTextFieldFactory.password(
            label: 'Senha do ADM',
            onChanged: (v) => value = v,
            onSubmitted: (_) => Navigator.of(dialogContext).pop(value),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(value), child: const Text('Confirmar')),
        ],
      ),
    );
  }

  static Future<Map<String, String>?> editFields({
    required String title,
    required List<AdminField> fields,
    String saveLabel = 'Salvar',
  }) async {
    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return null;
    final values = {for (final f in fields) f.key: f.initial};
    return showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final f in fields) ...[
                  AppTextFieldComponent(
                    viewModel: f.money
                        ? AppTextFieldFactory.money(label: f.label, hint: f.hint, initialValue: f.initial, onChanged: (v) => values[f.key] = v)
                        : AppTextFieldFactory.text(
                            label: f.label, hint: f.hint, initialValue: f.initial, maxLength: f.maxLength, onChanged: (v) => values[f.key] = v),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(Map.of(values)), child: Text(saveLabel)),
        ],
      ),
    );
  }
}

/// Corpo das telas do Painel de ADM: largura máxima de 480 (painel compacto, ponto 76) e rolagem.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(padding: const EdgeInsets.all(AppSpacing.md), children: children),
        ),
      );
}

/// Título de seção dentro de uma tela do ADM.
class AdminSectionTitle extends StatelessWidget {
  const AdminSectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
        child: Text(text, style: AppTypography.titleSmall.copyWith(color: context.colors.textPrimary)),
      );
}

/// Números e datas digitados pelo ADM.
abstract final class AdminInput {
  /// "12,90" → 12.9; inválido → `null`.
  static double? number(String text) => PriceCostRowFactory.parse(text);

  /// 12.9 → "12,90"; inteiro sem casas quando [decimals] é 0.
  static String text(num v, {int decimals = 2}) => v.toStringAsFixed(decimals).replaceAll('.', ',');

  /// "dd/mm/aaaa" → início do dia, no horário do aparelho; inválido → `null`.
  static DateTime? date(String text) {
    final m = RegExp(r'^\s*(\d{1,2})/(\d{1,2})/(\d{4})\s*$').firstMatch(text);
    if (m == null) return null;
    final d = int.parse(m[1]!), mo = int.parse(m[2]!), y = int.parse(m[3]!);
    final value = DateTime(y, mo, d);
    return value.day == d && value.month == mo ? value : null;
  }

  /// Data → "dd/mm/aaaa".
  static String dateText(DateTime d) {
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year}';
  }

  /// Tamanho da API → tela (S/M/L → P/M/G).
  static String size(String code) => switch (code) { 'S' => 'P', 'L' => 'G', _ => code };
}
