import 'package:core/core.dart';

/// Rótulos do dashboard (027) no fuso de Palmas-TO (UTC−3 fixo), o mesmo dos cálculos do servidor.
abstract final class DashboardFormat {
  static const palmasOffset = Duration(hours: -3);

  static DateTime palmas(DateTime d) => d.toUtc().add(palmasOffset);

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// Rótulo do eixo: "14h" no "Hoje", "03/12" nos outros.
  static String axis(DateTime at, {required bool hourly}) {
    final l = palmas(at);
    return hourly ? '${_two(l.hour)}h' : '${_two(l.day)}/${_two(l.month)}';
  }

  /// "03/12/2026".
  static String day(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

  /// Título do período: "Hoje", "Últimos 7 dias", "01/11/2026 a 30/11/2026".
  static String period(DashboardPeriod p) => switch (p.kind) {
        DashboardPeriodKind.today => 'Hoje',
        DashboardPeriodKind.week => 'Últimos 7 dias',
        DashboardPeriodKind.month => 'Últimos 30 dias',
        DashboardPeriodKind.custom => p.from == null || p.to == null ? 'Intervalo' : '${day(p.from!)} a ${day(p.to!)}',
      };

  /// "1 pedido", "3 pedidos".
  static String count(int n, String one, String many) => '$n ${n == 1 ? one : many}';

  /// 4.75 → "4,75".
  static String average(double v) => v.toStringAsFixed(v == v.roundToDouble() ? 0 : (v * 10 == (v * 10).roundToDouble() ? 1 : 2)).replaceAll('.', ',');
}
